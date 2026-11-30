# Shared by scripts/install-app.sh and scripts/restart-app.sh. It is sourced, not run, and sets no shell
# options: the caller's `set -euo pipefail` applies. The bundle identifier, the process rule, the per-process
# quit and the background open are written here once.

AGENTIC_BUNDLE_ID="com.bernardopacheco.agentic"

# A process is an Agentic when its executable path ends in this. The path is compared as a whole, so spaces in
# the folders are fine, and the agent test copy (AgenticAgentTest.app) never matches.
AGENTIC_EXECUTABLE_SUFFIX="/Agentic.app/Contents/MacOS/Agentic"

# JavaScript for osascript: the normal quit (NSRunningApplication.terminate, which the app may refuse) of the
# one process whose id is the argument. In JXA a zero-argument method is invoked by reading it, so there are
# no parentheses. It never launches an app: an id with no running application does nothing.
AGENTIC_QUIT_SCRIPT='
function run(argv) {
    ObjC.import("AppKit");
    var app = $.NSRunningApplication.runningApplicationWithProcessIdentifier(parseInt(argv[0], 10));
    if (!app.isNil()) {
        app.terminate;
    }
    return "";
}'

# Prints one line per running Agentic app, debug or installed, from any checkout: its process id, a space, and
# its executable path. The list comes from ps, which shows each process's executable path (pgrep -f would also
# match a command line that only quotes the path). Prints nothing when none runs and succeeds. When ps cannot be
# read it fails, and the caller must stop: an unreadable list is not an empty one. The variable names avoid
# zsh's special parameters (path is tied to PATH; status, argv and the others are special too).
agentic_running_processes() {
    local listing process_id process_path
    listing="$(ps -axo pid=,comm=)" || return 1
    while read -r process_id process_path; do
        if [[ "$process_path" == *"$AGENTIC_EXECUTABLE_SUFFIX" ]]; then
            print -r -- "$process_id $process_path"
        fi
    done <<< "$listing"
    return 0
}

# Sends the normal quit to one process id. Callers pass only ids taken from agentic_running_processes.
agentic_quit_pid() {
    osascript -l JavaScript -e "$AGENTIC_QUIT_SCRIPT" "$1" >/dev/null 2>&1 || true
}

# Opens an app bundle in the background as restart-app.sh always has: without TMUX and TMUX_PANE, so the app
# does not inherit the pane it was started from; with -g, so it takes no focus; with -n, as a new instance;
# and with --behind, so its main window stays behind other apps' windows until the owner first activates it.
agentic_open_background() {
    env -u TMUX -u TMUX_PANE open -g -na "$1" --args --behind
}
