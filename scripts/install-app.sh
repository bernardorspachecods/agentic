#!/bin/zsh
# Installs this checkout's release build as /Applications/Agentic.app and opens it in the background. It is
# then the only Agentic that runs. Stops at the first failure with a message on stderr and a nonzero exit.
# It never kills an app: one that does not quit is reported, and nothing is installed.
#
#   scripts/install-app.sh
#   AGENTIC_INSTALL_DIR=<folder> scripts/install-app.sh   installs into that folder instead (for trying the steps)
# The shared process rule, per-process quit and background open are in scripts/app-common.sh.

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
source "$repo_root/scripts/app-common.sh"

install_dir="${AGENTIC_INSTALL_DIR:-/Applications}"
installed_app="$install_dir/Agentic.app"
# Beside the target, in the same folder, so the swap is a rename.
staging_app="$install_dir/.Agentic.app.installing"
previous_app="$install_dir/.Agentic.app.previous"
built_app="$repo_root/.build/release/Agentic.app"
build_log=""

# Settles the folder after any exit: a swap interrupted between its two moves leaves the old app at
# $previous_app and nothing at $installed_app, so the old app is moved back. The old copy is removed only when
# $installed_app exists, and the staging copy goes last, after that decision. It runs before anything else, so
# a run that starts after an interruption (a power loss, say) restores the old app first.
settle_swap() {
    if [[ ! -e "$installed_app" && ! -L "$installed_app" && ( -e "$previous_app" || -L "$previous_app" ) ]]; then
        print -u2 "[agentic] restoring the old app from $previous_app (an earlier install was interrupted)"
        if ! mv "$previous_app" "$installed_app"; then
            print -u2 "[agentic] could not restore the old app; it is at $previous_app"
        fi
    fi
    if [[ -e "$installed_app" || -L "$installed_app" ]]; then
        rm -rf "$previous_app" || print -u2 "[agentic] could not remove $previous_app"
    fi
    rm -rf "$staging_app" || true
    if [[ -n "$build_log" ]]; then
        rm -f "$build_log"
    fi
}
trap settle_swap EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
settle_swap

fail() {
    print -u2 "[agentic] $*"
    exit 1
}

print "[agentic] installing from this checkout"
branch="$(git -C "$repo_root" branch --show-current 2>/dev/null || true)"
commit="$(git -C "$repo_root" rev-parse --short HEAD 2>/dev/null || true)"
print "[agentic] branch: ${branch:-(detached)}"
print "[agentic] commit: ${commit:-unknown}"
if [[ -n "$(git -C "$repo_root" status --porcelain 2>/dev/null || true)" ]]; then
    print "[agentic] the checkout has uncommitted changes; they are installed as they are"
fi

print "[agentic] building the release app…"
build_log="$(mktemp)"
if ! "$repo_root/scripts/build-app.sh" release >"$build_log" 2>&1; then
    tail -n 40 "$build_log" >&2
    fail "the release build failed; nothing was changed"
fi

print "[agentic] copying the bundle beside $installed_app"
rm -rf "$staging_app"
if ! ditto "$built_app" "$staging_app"; then
    fail "could not copy the bundle to $staging_app; nothing was installed"
fi
if ! codesign --verify --deep --strict "$staging_app" >/dev/null 2>&1; then
    fail "the copy's signature does not verify; nothing was installed"
fi
channel="$(/usr/libexec/PlistBuddy -c "Print :AgenticBuildChannel" "$staging_app/Contents/Info.plist" 2>/dev/null || true)"
if [[ "$channel" != "release" ]]; then
    fail "the copy's AgenticBuildChannel is '${channel:-missing}', not release; nothing was installed"
fi

print "[agentic] closing running Agentic apps"
# An unreadable list stops the install before anything is closed or moved; an empty one is success.
running="$(agentic_running_processes)" || fail "could not read the list of running Agentic apps; nothing was closed or moved"
if [[ -n "$running" ]]; then
    # Each running process gets the normal quit, by the id from this list only. Nothing is sent when none runs,
    # since a quit to an app that is not running would launch it.
    for line in "${(@f)running}"; do
        agentic_quit_pid "${line%% *}"
    done
    for _ in {1..50}; do
        running="$(agentic_running_processes)" || fail "could not read the list of running Agentic apps; nothing was installed"
        [[ -z "$running" ]] && break
        sleep 0.2
    done
    if [[ -n "$running" ]]; then
        print -u2 "[agentic] still running after 10 seconds:"
        print -u2 -- "$running"
        fail "an app did not quit (it may be refusing because a save failed); nothing was installed and nothing was killed"
    fi
fi

print "[agentic] putting the new bundle in place"
if [[ -e "$installed_app" || -L "$installed_app" ]]; then
    rm -rf "$previous_app"
    if ! mv "$installed_app" "$previous_app"; then
        fail "could not move $installed_app aside; the installed app is unchanged"
    fi
    if ! mv "$staging_app" "$installed_app"; then
        if mv "$previous_app" "$installed_app"; then
            fail "could not put the new app in place; the old app is back in $installed_app"
        fi
        fail "could not put the new app in place, and the old app could not be moved back; it is at $previous_app"
    fi
else
    if ! mv "$staging_app" "$installed_app"; then
        fail "could not move the new app to $installed_app; nothing was installed"
    fi
fi

# The executable the running process must be: the installed bundle's, with its folder resolved.
installed_exec="$(cd "$installed_app/Contents/MacOS" 2>/dev/null && pwd -P || true)/Agentic"

print "[agentic] opening $installed_app in the background"
if ! agentic_open_background "$installed_app"; then
    fail "could not open $installed_app; the new app is installed"
fi
for _ in {1..50}; do
    running="$(agentic_running_processes)" || fail "could not read the list of running Agentic apps; the new app is installed"
    if [[ "$running" == *" $installed_exec"* ]]; then
        break
    fi
    sleep 0.2
done
if [[ -z "$running" ]]; then
    fail "$installed_app did not start within 10 seconds; the new app is installed"
fi
lines=("${(@f)running}")
if (( ${#lines[@]} != 1 )) || [[ "${lines[1]#* }" != "$installed_exec" ]]; then
    print -u2 "[agentic] running Agentic processes:"
    print -u2 -- "$running"
    fail "the one Agentic that runs must be the installed app ($installed_exec) and the only one; the new app is installed"
fi

print "[agentic] installed ${branch:-(detached)} ${commit:-unknown} as $installed_app (pid ${lines[1]%% *})"
