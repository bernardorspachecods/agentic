#!/bin/zsh

set -euo pipefail
setopt no_bg_nice

scripts="$(cd -- "$(dirname -- "$0")" && pwd)"
fixture="$(mktemp -d "${TMPDIR:-/tmp}/check-restart.XXXXXX")"
own_app=""
trap '[[ -z "$own_app" ]] || kill "$own_app" 2>/dev/null || true; rm -rf -- "$fixture"' EXIT
physical="$(cd -- "$fixture" && pwd -P)"
checkout="$physical/checkout"

mkdir -p "$checkout/scripts" "$fixture/bin"
cp "$scripts/restart-app.sh" "$scripts/app-common.sh" "$checkout/scripts/"

stub() {
    print -r -- "#!/bin/zsh -f
$2" > "$1"
    chmod +x "$1"
}
stub "$checkout/scripts/build-app.sh" "print -r -- \"\$1\" >> '$fixture/built'"
stub "$fixture/bin/ps" "[[ ! -e '$fixture/unreadable' ]] && cat '$fixture/processes'"
stub "$fixture/bin/osascript" "print -r -- \"\${@[-1]}\" >> '$fixture/quit'
[[ -e '$fixture/refuses' ]] || sed -i '' \"/^\${@[-1]} /d\" '$fixture/processes'"
stub "$fixture/bin/open" "print -r -- \"\$*\" >> '$fixture/opened'"
stub "$fixture/bin/sleep" ""

suffix="Agentic.app/Contents/MacOS/Agentic"
start() {
    rm -f "$fixture/quit" "$fixture/built" "$fixture/opened" "$fixture/unreadable" "$fixture/refuses"
    [[ -z "$own_app" ]] || kill "$own_app" 2>/dev/null || true
    /bin/sleep 60 >/dev/null 2>&1 &
    own_app=$!
    print -r -- "900001 /Applications/$suffix
900002 $physical/other/.build/debug/$suffix
900003 $checkout/.claude/worktrees/task/.build/debug/$suffix
900004 $checkout/.build/debug/AgenticAgentTest.app/Contents/MacOS/Agentic
$own_app $checkout/.build/arm64-apple-macosx/debug/$suffix" > "$fixture/processes"
}

restart() {
    result=0
    output="$(PATH="$fixture/bin:$PATH" zsh -f "$checkout/scripts/restart-app.sh" 2>&1)" || result=$?
}

read_log() {
    [[ ! -e "$fixture/$1" ]] || cat "$fixture/$1"
}

expect() {
    local name="$1" wanted="$2" got="$3"
    if [[ "$got" != "$wanted" ]]; then
        print "FAIL restart: $name: wanted '$wanted', got '$got'; fix scripts/restart-app.sh or scripts/app-common.sh. Output: $output"
        exit 1
    fi
    print "PASS restart: $name"
}

start
restart
expect "a restart succeeds" 0 "$result"
expect "only this checkout's app is asked to quit" "$own_app" "$(read_log quit)"
expect "the debug app is built" "debug" "$(read_log built)"
expect "this checkout's debug app opens behind" "-g -na $checkout/.build/debug/Agentic.app --args --behind" "$(read_log opened)"

start
touch "$fixture/refuses"
restart
expect "an app that will not quit stops the restart" 1 "$result"
expect "the message names its pid" "named" "$([[ "$output" == *"$own_app $checkout/.build/"* ]] && print named)"
expect "it is not killed" "alive" "$(kill -0 "$own_app" 2>/dev/null && print alive)"
expect "nothing is built or opened over it" "" "$(read_log built)$(read_log opened)"

start
touch "$fixture/unreadable"
restart
expect "an unreadable process list stops the restart" 1 "$result"
expect "nothing is quit, built or opened blind" "" "$(read_log quit)$(read_log built)$(read_log opened)"
