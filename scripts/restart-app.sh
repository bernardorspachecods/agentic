#!/bin/zsh

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
source "$repo_root/scripts/app-common.sh"
app_bundle="$repo_root/.build/debug/Agentic.app"

checkout_processes() {
    local listing line
    listing="$(agentic_running_processes)" || return 1
    for line in "${(@f)listing}"; do
        if [[ "${line#* }" == "$repo_root/.build/"* ]]; then
            print -r -- "$line"
        fi
    done
    return 0
}

print "[agentic] closing this checkout's app…"
agentic_quit_and_wait checkout_processes "nothing was built" || exit 1

print "[agentic] building…"
"$repo_root/scripts/build-app.sh" debug >/dev/null

print "[agentic] starting a new instance"
agentic_open_background "$app_bundle"
