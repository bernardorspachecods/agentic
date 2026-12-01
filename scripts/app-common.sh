AGENTIC_BUNDLE_ID="com.bernardopacheco.agentic"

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

agentic_open_background() {
    env -u TMUX -u TMUX_PANE open -g -na "$1" --args --behind
}
