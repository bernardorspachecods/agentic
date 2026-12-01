#!/bin/zsh

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
app_bundle="$repo_root/.build/debug/AgenticAgentTest.app"
process_pattern="^$repo_root/\.build/.*/AgenticAgentTest\.app/Contents/MacOS/AgenticAgentTest( |$)"
bundle_identifier="com.bernardopacheco.agentic.agenttest"
support="$HOME/Library/Application Support"

quit_test_copy() {
    pkill -TERM -f "$process_pattern" 2>/dev/null || true
    for _ in {1..20}; do
        pgrep -f "$process_pattern" >/dev/null || return 0
        sleep 0.1
    done
    pkill -KILL -f "$process_pattern" 2>/dev/null || true
}

if [[ "${1:-}" == "--quit" ]]; then
    quit_test_copy
    exit 0
fi

quit_test_copy
"$repo_root/scripts/build-app.sh" agenttest >/dev/null
mkdir -p "$support/Agentic-agenttest"
if [[ -f "$support/Agentic/repos.json" ]]; then
    cp "$support/Agentic/repos.json" "$support/Agentic-agenttest/repos.json"
fi
open -g -n -a "$app_bundle" --args "$@"

for _ in {1..50}; do
    app_pid="$(pgrep -f "$process_pattern" | head -n 1 || true)"
    [[ -n "$app_pid" ]] && break
    sleep 0.1
done
if [[ -z "${app_pid:-}" ]]; then
    print -u2 "[agentic] the agent test copy did not start"
    exit 1
fi
print "bundle_id=$bundle_identifier pid=$app_pid"
