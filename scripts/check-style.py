#!/usr/bin/env python3
"""Enforces that views name no style: one source of truth, no divergence.

Every Swift file under Sources/AgenticApp, except Sources/AgenticApp/DesignSystem*.swift (the only
place a font, color, opacity or number for spacing may be written), is scanned. A view applies a
text role (`.textRole(.caption)`), a style modifier (`.attentionColor(...)`) or a DesignSystem
constant (`DesignSystem.Space.md`). It does not write:

  font         `.font(`, `.fontWeight(`, `.fontDesign(`, `.bold()`, `.italic()`, `.monospaced()`
               (use `.textRole(_:)`; `.monospacedDigit()` stays allowed: it changes no size or weight)
  foreground   `.foregroundStyle(` and `.foregroundColor(`
  tint         `.tint(` and `.accentColor(`
  opacity      `.opacity(`
  color        `Color(`, `Color.`, `NSColor`, `UIColor`, `CGColor`, `NSFont`, `UIFont`
  background   `.background(` with an implicit style (`.bar`, `.red`), a `Color` or a number
  shape-style  `.fill(`, `.stroke(`, `.border(`, `.shadow(` with the same kind of argument
  geometry     a numeric literal in `.padding(`, `.frame(`, `.offset(`, `.scaleEffect(`,
               `.lineSpacing(`, `.cornerRadius(`, or after `spacing:`, `lineSpacing:`,
               `cornerRadius:`, `minLength:`, `fontSize:`

Legitimate, so never flagged: `.padding(DesignSystem.x)`, `.frame(maxWidth: .infinity)`,
`.foregroundStyle(DesignSystem.x)` (the argument names only DesignSystem values), `.background(
SomeView(...))` (a view, not a style), controls and styles the system provides
(`.buttonStyle(.plain)`, `.controlSize(.small)`: not checked, a known gap), and anything inside a string or a comment.

Ratchet: scripts/style-baseline.json pins the number of violations per file. A file can only go
down: a new violation, a file not in the baseline with a violation, or a count above its pin fails;
a count below its pin fails until the pin is lowered (--update). There is no allowlist and no
comment that excuses a line.

  check-style.sh               self-test, then check; exit 1 on any violation
  check-style.sh --init        create the baseline from the real counts (once)
  check-style.sh --update      lower pins to the current counts (refuses new violations)
  check-style.sh --self-test   prove every rule can fail, on scripts/style-fixtures
"""
import importlib.util
import json
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
BASELINE = os.path.join(ROOT, "scripts", "style-baseline.json")
APP_DIR = "Sources/AgenticApp"
FIXTURES = os.path.join(ROOT, "scripts", "style-fixtures")
TEXT_FILE = APP_DIR + "/DesignSystemText.swift"
SYSTEM_FILE = APP_DIR + "/DesignSystem.swift"
STYLES_FILE = APP_DIR + "/DesignSystemStyles.swift"

# The comment and string masker is shared with the function-size check: one implementation.
_spec = importlib.util.spec_from_file_location(
    "check_function_size", os.path.join(ROOT, "scripts", "check-function-size.py"))
_function_size = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_function_size)
mask = _function_size.mask

# Style calls: (call name -> rule, strictness). Strict (True) calls must also take a DesignSystem
# value; None means the call is a style choice by itself (`.bold()`), so it is always flagged.
STYLE_CALLS = {
    "font": ("font", True),
    "fontWeight": ("font", True),
    "fontDesign": ("font", True),
    "fontWidth": ("font", True),
    "bold": ("font", None),
    "italic": ("font", None),
    "monospaced": ("font", None),
    "foregroundStyle": ("foreground", True),
    "foregroundColor": ("foreground", True),
    "tint": ("tint", True),
    "accentColor": ("tint", True),
    "opacity": ("opacity", True),
    "background": ("background", False),
    "fill": ("shape-style", False),
    "stroke": ("shape-style", False),
    "border": ("shape-style", False),
    "shadow": ("shape-style", False),
}
GEOMETRY_CALLS = ("padding", "frame", "offset", "scaleEffect", "lineSpacing", "cornerRadius")
GEOMETRY_LABELS = ("spacing", "lineSpacing", "cornerRadius", "minLength", "fontSize")

CALL_RE = re.compile(r"(?<![\w])\.(%s)\s*\(" % "|".join(sorted(set(STYLE_CALLS) | set(GEOMETRY_CALLS))))
LABEL_RE = re.compile(r"(?<![\w.])(%s)\s*:" % "|".join(GEOMETRY_LABELS))
COLOR_RE = re.compile(r"(?<![\w])(?:(?:Color|NSColor|UIColor|CGColor)\s*[.(]|(?:NSFont|UIFont)\b)")
NUMBER_RE = re.compile(r"(?<![\w])\.?\d")
IMPLICIT_MEMBER_RE = re.compile(r"(?<![\w)\]?!.])\.[A-Za-z_]")
TYPE_TOKEN_RE = re.compile(r"(?<![\w])(?:Color|NSColor|UIColor|CGColor|Font|NSFont|UIFont|Material)\b")


def is_exempt(relpath):
    """The DesignSystem files are the only place a style may be written."""
    name = relpath.rsplit("/", 1)[-1]
    return relpath.startswith(APP_DIR + "/") and name.startswith("DesignSystem") and name.endswith(".swift")


def balanced_end(text, start):
    """Index of the ')' that closes the '(' at text[start]; len(text) when unclosed."""
    depth = 0
    for index in range(start, len(text)):
        char = text[index]
        if char == "(":
            depth += 1
        elif char == ")":
            depth -= 1
            if depth == 0:
                return index
    return len(text)


def label_value_end(text, start):
    """End of the value after a label: the next ',' or unmatched ')' at depth 0."""
    depth = 0
    for index in range(start, len(text)):
        char = text[index]
        if char in "([{":
            depth += 1
        elif char in ")]}":
            if depth == 0:
                return index
            depth -= 1
        elif char == "," and depth == 0:
            return index
    return len(text)


def has_style_literal(args):
    return bool(NUMBER_RE.search(args) or IMPLICIT_MEMBER_RE.search(args) or TYPE_TOKEN_RE.search(args))


def scan_text(text):
    """Return a sorted list of (line, rule, snippet) for one Swift source text."""
    masked = mask(text)
    found = []
    spans = []  # argument spans already reported, so one mistake is one violation

    def line_of(index):
        return masked.count("\n", 0, index) + 1

    def snippet(start, end):
        return " ".join(text[start:end].split())

    for match in CALL_RE.finditer(masked):
        name = match.group(1)
        open_paren = match.end() - 1
        close = balanced_end(masked, open_paren)
        args = masked[open_paren + 1:close]
        bad = False
        if name in STYLE_CALLS:
            rule, strict = STYLE_CALLS[name]
            bad = strict is None or has_style_literal(args) or (strict and "DesignSystem." not in args)
        else:
            rule = "geometry"
            bad = bool(NUMBER_RE.search(args))
        if bad:
            found.append((line_of(match.start()), rule, snippet(match.start(), close + 1)))
            spans.append((match.start(), close + 1))

    for match in LABEL_RE.finditer(masked):
        end = label_value_end(masked, match.end())
        if NUMBER_RE.search(masked[match.end():end]) and not any(a <= match.start() < b for a, b in spans):
            found.append((line_of(match.start()), "geometry", snippet(match.start(), end)))
            spans.append((match.start(), end))

    for match in COLOR_RE.finditer(masked):
        if not any(a <= match.start() < b for a, b in spans):
            found.append((line_of(match.start()), "color", snippet(match.start(), match.end())))
    return sorted(found)


def collect_counts(root=ROOT):
    """Return ({relpath: [(line, rule, snippet)]} for every scanned file with a violation, files scanned)."""
    violations = {}
    scanned = 0
    for dirpath, _, filenames in os.walk(os.path.join(root, APP_DIR)):
        for filename in sorted(filenames):
            if not filename.endswith(".swift"):
                continue
            path = os.path.join(dirpath, filename)
            relpath = os.path.relpath(path, root).replace(os.sep, "/")
            if is_exempt(relpath):
                continue
            scanned += 1
            with open(path, encoding="utf-8") as handle:
                found = scan_text(handle.read())
            if found:
                violations[relpath] = found
    return violations, scanned


# --- Messages that teach: they name the roles and constants, read from the DesignSystem files. ---

def read_doc_cases(path, enum_name):
    """Return [(case name, doc line)] for `enum_name`, read from its `///` comments."""
    try:
        with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
            lines = handle.read().splitlines()
    except OSError:
        return []
    cases, doc, inside = [], "", False
    for line in lines:
        stripped = line.strip()
        if re.match(r"enum %s\b" % enum_name, stripped):
            inside = True
        elif inside and re.match(r"(?:static )?(?:var|func)\b", stripped):
            break  # the first member after the cases
        elif inside and stripped.startswith("///"):
            doc = (doc + " " + stripped[3:].strip()).strip()
        elif inside and stripped.startswith("case "):
            cases.append((stripped[5:].strip(), doc))
            doc = ""
    return cases


def read_space_scale():
    try:
        with open(os.path.join(ROOT, SYSTEM_FILE), encoding="utf-8") as handle:
            text = handle.read()
    except OSError:
        return []
    block = re.search(r"enum Space \{(.*?)\n    \}", text, re.S)
    if not block:
        return []
    return re.findall(r"static let (\w+): CGFloat = (\d+)", block.group(1))


def read_style_modifiers():
    """Return [(doc, name)] for each `func` of DesignSystemStyles.swift, with its whole `///` block."""
    try:
        with open(os.path.join(ROOT, STYLES_FILE), encoding="utf-8") as handle:
            lines = handle.read().splitlines()
    except OSError:
        return []
    found, doc = [], []
    for line in lines:
        stripped = line.strip()
        if stripped.startswith("///"):
            doc.append(stripped[3:].strip())
            continue
        match = re.match(r"func (\w+)\(", stripped)
        if match:
            found.append((" ".join(doc), match.group(1)))
        doc = []
    return found


def fix_text(rule):
    roles = "pick a role from `TextRole` (list below) and write `.textRole(.role)`"
    return {
        "font": "A font is chosen by a text role, never by a view: %s. Drop the neighboring `.foregroundStyle` when the role carries that color." % roles,
        "foreground": "A text color is chosen by a text role, never by a view: %s. If only a color is needed, use a modifier from %s (`.attentionColor(_:)`) or add a role." % (roles, STYLES_FILE),
        "tint": "A tint is a meaning, not a color: use a modifier from %s (`.usageGaugeTint(isLate:)`) or add one there." % STYLES_FILE,
        "opacity": "An opacity is part of a style: define it once in %s (a modifier or a constant) and use that." % SYSTEM_FILE,
        "color": "A color is never written in a view: use a text role (`.textRole(_:)`), a modifier from %s, or a constant defined in a DesignSystem file." % STYLES_FILE,
        "background": "A background style is a meaning: use a modifier from %s (`.menuRowBackground(isHighlighted:)`, `.barBackground()`) or add one there." % STYLES_FILE,
        "shape-style": "A fill, stroke, border or shadow is part of a style: add a modifier in %s and use it." % STYLES_FILE,
        "geometry": "A spacing, size or radius is a constant, never a number in a view: use `DesignSystem.Space.<step>` (scale below) or a named constant in %s, and add one there when none fits." % SYSTEM_FILE,
    }[rule]


def reference_text():
    lines = ["", "Where the styles live (read from the DesignSystem files):"]
    roles = read_doc_cases(TEXT_FILE, "TextRole")
    if roles:
        lines.append("  Text roles, applied with `.textRole(.name)` (%s):" % TEXT_FILE)
        lines.extend("    .%s: %s" % (name, doc) for name, doc in roles)
    mods = read_style_modifiers()
    if mods:
        lines.append("  Style modifiers (%s):" % STYLES_FILE)
        lines.extend("    .%s(...): %s" % (name, doc) for doc, name in mods)
    space = read_space_scale()
    if space:
        lines.append("  Spacing scale, `DesignSystem.Space.<step>` (%s): %s" % (
            SYSTEM_FILE, ", ".join("%s=%s" % pair for pair in space)))
    lines.append("  Other sizes: named constants in %s (for example `DesignSystem.usagePopoverWidth`)." % SYSTEM_FILE)
    return lines


def describe(relpath, violation):
    line, rule, text = violation
    return "%s:%d: [%s] `%s` names a style in a view. %s" % (relpath, line, rule, text, fix_text(rule))


def evaluate(violations, baseline):
    """Return (hard, soft). Hard: new violations or a count above the pin. Soft: a pin to lower."""
    hard, soft = [], []
    for relpath in sorted(violations):
        count = len(violations[relpath])
        pin = baseline.get(relpath, 0)
        if count > pin:
            hard.extend(describe(relpath, v) for v in violations[relpath])
            hard.append("%s: %d violations, the baseline allows %d. Fix them; the baseline never goes up."
                        % (relpath, count, pin))
        elif count < pin:
            soft.append("%s: %d violations, below its pin of %d. Lower the pin: scripts/check-style.sh --update."
                        % (relpath, count, pin))
    for relpath in sorted(baseline):
        if relpath not in violations:
            soft.append("%s: pinned at %d but now has no violations (or is gone). Remove the pin: scripts/check-style.sh --update."
                        % (relpath, baseline[relpath]))
    return hard, soft


def read_baseline(path=BASELINE):
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        data = json.load(handle)
    if not isinstance(data, dict):
        raise ValueError("the baseline root must be a JSON object")
    for key, count in data.items():
        if not isinstance(count, int) or isinstance(count, bool) or count <= 0:
            raise ValueError("invalid pin for %s: %r (pins are positive; remove a file at 0)" % (key, count))
        if not key.startswith(APP_DIR + "/") or is_exempt(key):
            raise ValueError("invalid pin for %s: only files under %s outside DesignSystem*.swift can be pinned" % (key, APP_DIR))
    return data


def serialize(pins):
    return json.dumps(pins, indent=2, sort_keys=True) + "\n"


def self_test():
    failures = []

    def expect(label, condition):
        if not condition:
            failures.append(label)

    # Every rule must fail on the violations fixture, on exactly the annotated lines.
    with open(os.path.join(FIXTURES, "Violations.swift"), encoding="utf-8") as handle:
        source = handle.read()
    expected = set()
    for number, line in enumerate(source.splitlines(), 1):
        mark = re.search(r"// expect: ([\w-]+)", line)
        if mark:
            expected.add((number, mark.group(1)))
    got = {(line, rule) for line, rule, _ in scan_text(source)}
    expect("violations fixture: missing %s" % sorted(expected - got), expected <= got)
    expect("violations fixture: unexpected %s" % sorted(got - expected), got <= expected)
    rules = {rule for _, rule in expected}
    for rule in ("font", "foreground", "tint", "opacity", "color", "background", "shape-style", "geometry"):
        expect("violations fixture: rule %s has no failing case" % rule, rule in rules)

    # Legitimate code must pass: roles, DesignSystem values, system controls, strings and comments.
    with open(os.path.join(FIXTURES, "Clean.swift"), encoding="utf-8") as handle:
        clean = scan_text(handle.read())
    expect("clean fixture: false positives %s" % clean, not clean)

    expect("DesignSystem files are exempt", is_exempt("Sources/AgenticApp/DesignSystemText.swift")
           and is_exempt("Sources/AgenticApp/DesignSystem.swift"))
    expect("other app files are not exempt", not is_exempt("Sources/AgenticApp/MenuBarPanel.swift"))

    one = {"a.swift": [(1, "font", ".font(.caption)")]}
    two = {"a.swift": [(1, "font", "x"), (2, "font", "y")]}
    cases = [
        ("new violation in an unpinned file fails", one, {}, 2, 0),
        ("a count above its pin fails", two, {"a.swift": 1}, 3, 0),
        ("a count below its pin asks to lower", one, {"a.swift": 2}, 0, 1),
        ("a pin for a clean file asks to remove", {}, {"a.swift": 2}, 0, 1),
        ("a count at its pin passes", two, {"a.swift": 2}, 0, 0),
        ("a clean file passes", {}, {}, 0, 0),
    ]
    for label, current, pins, want_hard, want_soft in cases:
        hard, soft = evaluate(current, pins)
        expect("%s: hard=%d soft=%d, expected hard=%d soft=%d" % (label, len(hard), len(soft), want_hard, want_soft),
               len(hard) == want_hard and len(soft) == want_soft)

    # The check must not pass vacuously: the app is scanned, and the messages can name the roles.
    _, scanned = collect_counts()
    expect("no Swift file was scanned under %s" % APP_DIR, scanned > 0)
    expect("the text roles cannot be read from %s" % TEXT_FILE, len(read_doc_cases(TEXT_FILE, "TextRole")) > 0)
    expect("the spacing scale cannot be read from %s" % SYSTEM_FILE, len(read_space_scale()) > 0)

    if failures:
        for failure in failures:
            print("SELF-TEST FAIL: " + failure, file=sys.stderr)
        return 1
    print("Style self-test OK (%d expected violations over %d rules, %d rule cases)."
          % (len(expected), len(rules), len(cases)))
    return 0


def main(argv):
    mode = argv[1] if len(argv) > 1 else "check"
    if mode == "--self-test":
        return self_test()
    if mode not in ("check", "--check", "--update", "--init"):
        print("usage: check-style.sh [--init|--update|--self-test]", file=sys.stderr)
        return 2
    if self_test() != 0:
        return 1
    violations, scanned = collect_counts()
    if mode == "--init":
        if os.path.exists(BASELINE):
            print("Baseline already exists; --init does not replace it.", file=sys.stderr)
            return 1
        with open(BASELINE, "w", encoding="utf-8") as handle:
            handle.write(serialize({path: len(found) for path, found in violations.items()}))
        print("Style baseline created with %d files." % len(violations))
        return 0
    try:
        baseline = read_baseline()
    except ValueError as error:
        print("scripts/style-baseline.json: %s" % error, file=sys.stderr)
        return 1
    hard, soft = evaluate(violations, baseline)
    if mode == "--update":
        if hard:
            for message in hard:
                print(message, file=sys.stderr)
            print("Baseline not updated: fix the violations above first.", file=sys.stderr)
            return 1
        pins = {path: len(found) for path, found in violations.items() if path in baseline}
        serialized = serialize(pins)
        current = open(BASELINE, encoding="utf-8").read() if os.path.exists(BASELINE) else None
        if current == serialized:
            print("Style baseline already up to date.")
        else:
            with open(BASELINE, "w", encoding="utf-8") as handle:
                handle.write(serialized)
            print("Style baseline updated in scripts/style-baseline.json.")
        return 0
    for message in hard + soft:
        print(message, file=sys.stderr)
    if hard or soft:
        if hard:
            print("\n".join(reference_text()), file=sys.stderr)
        return 1
    legacy = sum(len(found) for found in violations.values())
    print("Style OK: %d view files scanned, %d legacy violations left in the baseline (%d files)."
          % (scanned, legacy, len(violations)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
