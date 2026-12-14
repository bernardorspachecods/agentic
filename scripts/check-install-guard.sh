#!/bin/zsh

set -euo pipefail

guard="$(cd -- "$(dirname -- "$0")" && pwd)/install-guard.sh"
repo="$(mktemp -d)"
trap 'rm -rf "$repo"' EXIT

commit() {
    git -C "$repo" -c user.name=check -c user.email=check@example.invalid -c commit.gpgsign=false \
        -c core.hooksPath=/dev/null commit -q --allow-empty -m "$1"
}

expect() {
    local name="$1" wanted="$2" text="$3" output result=0
    output="$("$guard" "$repo" 2>&1)" || result=$?
    if [[ "$result" != "$wanted" || "$output" != *"$text"* ]]; then
        print "FAIL install guard: $name: wanted exit $wanted with '$text', got exit $result: $output"
        exit 1
    fi
    print "PASS install guard: $name"
}

git -C "$repo" init -q -b main
commit first
expect "a clean main is installed" 0 ""
git -C "$repo" switch -q -c task
commit work
expect "a clean branch that holds main is installed" 0 ""
touch "$repo/new-file"
expect "an uncommitted file is refused" 1 "uncommitted changes"
rm "$repo/new-file"
git -C "$repo" switch -q main
commit landed
git -C "$repo" switch -q task
expect "a branch behind main is refused" 1 "lacks commits that are on main"
rm -rf "$repo/.git"
expect "a folder that is not a checkout is refused" 1 "git cannot read"
