#!/bin/zsh

# Draws every state of the voice note panel into PNG files in <out-dir>, light and dark. It builds the debug app
# and runs its binary with --render-voice-note: no window is shown, nothing takes focus, and the app exits.
#
#   scripts/render-voice-note.sh <out-dir>

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "$0")/.." && pwd)"

if [[ $# -ne 1 ]]; then
    print -u2 "Uso: $0 <out-dir>"
    exit 2
fi

mkdir -p "$1"
out_dir="$(cd -- "$1" && pwd)"

"$repo_root/scripts/build-app.sh" debug >/dev/null
"$repo_root/.build/debug/Agentic.app/Contents/MacOS/Agentic" --render-voice-note "$out_dir"
print "Rendered: $out_dir"
