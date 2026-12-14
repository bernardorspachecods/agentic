#!/bin/zsh

set -euo pipefail

if [[ $# -ne 1 ]]; then
    print -u2 "usage: $0 <checkout>"
    exit 2
fi

checkout="$1"

refuse() {
    print -u2 "[agentic] not installing: $1"
    print -u2 "[agentic] $2, then run install-app.sh again; --force installs this checkout as it is"
    exit 1
}

changes="$(git -C "$checkout" status --porcelain)" || refuse "git cannot read $checkout" "fix the checkout"
if [[ -n "$changes" ]]; then
    refuse "the checkout has uncommitted changes, which the next install would lose" "commit them"
fi
if ! git -C "$checkout" merge-base --is-ancestor main HEAD; then
    refuse "this branch lacks commits that are on main, so the app would lose them" "merge main into it"
fi
