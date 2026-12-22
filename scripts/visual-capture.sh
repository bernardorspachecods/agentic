#!/bin/zsh

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
panels=(side-panel menu-panel)

if [[ $# -ne 1 ]]; then
    print -u2 "Uso: $0 <out-dir>"
    exit 2
fi

lock_state="$(ioreg -n Root -d1 -a | grep -A1 CGSSessionScreenIsLocked || true)"
if [[ "$lock_state" == *"<true/>"* ]]; then
    print -u2 "[agentic] the screen is locked: windows cannot be captured"
    exit 1
fi

mkdir -p "$1"
out_dir="$(cd -- "$1" && pwd)"

quit_test_copy() {
    "$repo_root/scripts/agent-test-app.sh" --quit >/dev/null 2>&1 || true
}
trap quit_test_copy EXIT

main_window_id() {
    swift - <<'SWIFT'
import CoreGraphics

let windows = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []
var best = (id: 0, area: 0.0)
for window in windows where window[kCGWindowOwnerName as String] as? String == "AgenticAgentTest"
    && window[kCGWindowIsOnscreen as String] as? Bool == true {
    let bounds = window[kCGWindowBounds as String] as? [String: Double] ?? [:]
    let area = (bounds["Width"] ?? 0) * (bounds["Height"] ?? 0)
    if area > best.area, let id = window[kCGWindowNumber as String] as? Int {
        best = (id, area)
    }
}
if best.id != 0 {
    print(best.id)
}
SWIFT
}

capture_panel() {
    local panel="$1"
    local window_id=""

    "$repo_root/scripts/agent-test-app.sh" "--$panel" >/dev/null

    for _ in {1..30}; do
        window_id="$(main_window_id 2>/dev/null || true)"
        [[ -n "$window_id" ]] && break
        sleep 1
    done
    if [[ -z "$window_id" ]]; then
        print -u2 "[agentic] the agent test copy has no window for $panel"
        exit 1
    fi
    sleep 3
    window_id="$(main_window_id)"

    screencapture -x -o -l "$window_id" "$out_dir/$panel.png"
    quit_test_copy
    print "$out_dir/$panel.png"
}

for panel in "${panels[@]}"; do
    capture_panel "$panel"
done
