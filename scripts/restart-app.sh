#!/bin/zsh

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
app_bundle="$repo_root/.build/debug/Agentic.app"
bundle_identifier="com.bernardopacheco.agentic"

stop_running_app() {
    osascript \
        -e "tell application id \"$bundle_identifier\" to quit" \
        >/dev/null 2>&1 || true

    local -a app_pids
    app_pids=("${(@f)$(pgrep -f "$repo_root/.build/.*Agentic" 2>/dev/null || true)}")

    for pid in "${app_pids[@]}"; do
        kill -TERM "$pid" 2>/dev/null || true
    done

    if (( ${#app_pids[@]} > 0 )); then
        sleep 0.2
    fi

    for pid in "${app_pids[@]}"; do
        if kill -0 "$pid" 2>/dev/null; then
            kill -KILL "$pid" 2>/dev/null || true
        fi
    done
}

print "[agentic] closing old instances…"
stop_running_app

print "[agentic] building…"
"$repo_root/scripts/build-app.sh" debug >/dev/null

print "[agentic] starting a new instance"
# The app must not inherit the pane it was restarted from: `bkf` would place windows beside it.
# `-g` opens it in the background, so a restart never takes the owner's focus from the app in front.
# `--behind` keeps its main window behind other apps' windows until the owner first activates it (`StayBehind`).
env -u TMUX -u TMUX_PANE open -g -na "$app_bundle" --args --behind
