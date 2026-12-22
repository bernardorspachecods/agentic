AGENTIC_EXECUTABLE_SUFFIX="/Agentic.app/Contents/MacOS/Agentic"

AGENTIC_QUIT_SCRIPT='
function run(argv) {
    ObjC.import("AppKit");
    var app = $.NSRunningApplication.runningApplicationWithProcessIdentifier(parseInt(argv[0], 10));
    if (app.isNil()) {
        return "missing";
    }
    return app.terminate ? "sent" : "refused";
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

agentic_quit_plist() {
    local label="$1" pid="$2" dir="$3" plist="$4" index=0 argument
    local arguments=(/usr/bin/osascript -l JavaScript -e "$AGENTIC_QUIT_SCRIPT" "$pid")
    plutil -create xml1 "$plist" || return 1
    plutil -insert Label -string "$label" "$plist" || return 1
    plutil -insert ProgramArguments -array "$plist" || return 1
    for argument in "${arguments[@]}"; do
        plutil -insert "ProgramArguments.$index" -string "$argument" "$plist" || return 1
        index=$((index + 1))
    done
    plutil -insert RunAtLoad -bool YES "$plist" || return 1
    plutil -insert StandardOutPath -string "$dir/answer" "$plist" || return 1
    plutil -insert StandardErrorPath -string "$dir/error" "$plist" || return 1
}

agentic_quit_pid() {
    local pid="$1" dir label answer="" error_text="" reason="" loaded=0 _
    dir="$(mktemp -d "${TMPDIR:-/tmp}/agentic-quit-XXXXXX")" || {
        print -u2 -- "[agentic] could not ask pid $pid to quit: no temporary folder"
        return 1
    }
    label="dev.agentic.${dir:t}"
    {
        if ! agentic_quit_plist "$label" "$pid" "$dir" "$dir/quit.plist"; then
            reason="could not write the quit job"
        elif ! launchctl bootstrap "gui/$UID" "$dir/quit.plist" 2>"$dir/bootstrap.error"; then
            reason="launchctl bootstrap failed: $(<"$dir/bootstrap.error")"
        else
            loaded=1
            for _ in {1..25}; do
                [[ -s "$dir/answer" ]] && break
                sleep 0.2
            done
            if [[ -f "$dir/answer" ]]; then
                answer="$(<"$dir/answer")"
            fi
            if [[ -s "$dir/error" ]]; then
                error_text="$(<"$dir/error")"
            fi
        fi
    } always {
        if (( loaded )) && ! launchctl bootout "gui/$UID/$label" 2>"$dir/bootout.error"; then
            print -u2 -- "[agentic] could not remove the quit job $label: $(<"$dir/bootout.error")"
        fi
        rm -rf -- "$dir" || print -u2 -- "[agentic] could not remove $dir"
    }
    case "$answer" in
        sent) return 0 ;;
        missing)
            if ! kill -0 "$pid" 2>/dev/null; then
                return 0
            fi
            reason="the app was not found, but pid $pid is still running"
            ;;
        refused)
            print -u2 -- "[agentic] pid $pid refused the quit request"
            return 0
            ;;
    esac
    if [[ -z "$reason" ]]; then
        if [[ -n "$error_text" ]]; then
            reason="osascript failed: $error_text"
        elif [[ -z "$answer" ]]; then
            reason="no answer within 5 seconds"
        else
            reason="unexpected answer '$answer'"
        fi
    fi
    print -u2 -- "[agentic] could not ask pid $pid to quit: $reason"
    return 1
}

agentic_quit_and_wait() {
    local list="$1" unchanged="$2" running line undelivered=0
    local unreadable="[agentic] could not read the list of running Agentic apps; $unchanged"
    running="$("$list")" || { print -u2 -- "$unreadable"; return 1; }
    [[ -z "$running" ]] && return 0
    for line in "${(@f)running}"; do
        agentic_quit_pid "${line%% *}" || undelivered=1
    done
    for _ in {1..50}; do
        running="$("$list")" || { print -u2 -- "$unreadable"; return 1; }
        [[ -z "$running" ]] && return 0
        sleep 0.2
    done
    print -u2 "[agentic] still running after 10 seconds:"
    print -u2 -- "$running"
    if (( undelivered )); then
        print -u2 "[agentic] a quit request could not be delivered (see above); $unchanged and nothing was killed"
    else
        print -u2 "[agentic] an app did not quit (it may be refusing because a save failed); $unchanged and nothing was killed"
    fi
    return 1
}

agentic_open_background() {
    env -u TMUX -u TMUX_PANE open -g -na "$1" --args --behind
}
