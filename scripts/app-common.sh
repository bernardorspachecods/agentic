AGENTIC_EXECUTABLE_SUFFIX="/Agentic.app/Contents/MacOS/Agentic"

AGENTIC_QUIT_SCRIPT='
function run(argv) {
    ObjC.import("AppKit");
    var app = $.NSRunningApplication.runningApplicationWithProcessIdentifier(parseInt(argv[0], 10));
    if (!app.isNil()) {
        app.terminate;
    }
    return "";
}'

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

agentic_quit_pid() {
    osascript -l JavaScript -e "$AGENTIC_QUIT_SCRIPT" "$1" >/dev/null 2>&1 || true
}

agentic_quit_and_wait() {
    local list="$1" unchanged="$2" running line
    local unreadable="[agentic] could not read the list of running Agentic apps; $unchanged"
    running="$("$list")" || { print -u2 -- "$unreadable"; return 1; }
    [[ -z "$running" ]] && return 0
    for line in "${(@f)running}"; do
        agentic_quit_pid "${line%% *}"
    done
    for _ in {1..50}; do
        running="$("$list")" || { print -u2 -- "$unreadable"; return 1; }
        [[ -z "$running" ]] && return 0
        sleep 0.2
    done
    print -u2 "[agentic] still running after 10 seconds:"
    print -u2 -- "$running"
    print -u2 "[agentic] an app did not quit (it may be refusing because a save failed); $unchanged and nothing was killed"
    return 1
}

agentic_open_background() {
    env -u TMUX -u TMUX_PANE open -g -na "$1" --args --behind
}
