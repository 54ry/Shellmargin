#!/bin/bash
set -euo pipefail
if [[ $# -gt 1 || ( $# == 1 && $1 != --bash ) ]]; then
    printf '%s\n' 'Usage: install.sh [--bash]' >&2
    exit 2
fi
project=$(dirname "$(readlink -f -- "${BASH_SOURCE[0]}")")
destination="$HOME/.local/bin"

mkdir -p -- "$destination"
for name in codex codex-stock codex-update; do
    path="$destination/$name"
    if [[ -e $path || -L $path ]]; then
        if [[ ! -L $path || $(readlink -- "$path") != "$project/bin/$name" ]]; then
            printf 'Existing command at %s; installation stopped.\n' "$path" >&2
            exit 1
        fi
    fi
done
for name in codex codex-stock codex-update; do
    path="$destination/$name"
    [[ -L $path ]] || ln -s -- "$project/bin/$name" "$path"
done
printf '%s\n' 'Command links installed. Check Bash command resolution with type -a codex.'

if [[ ${1-} == --bash ]]; then
    source "$project/bin/common"
    read_selection
    [[ $current != stock && -f "$state_dir/releases/$current/verified" &&
        -x "$state_dir/releases/$current/codex" ]] || {
        printf '%s\n' 'Select a verified custom build before enabling Bash integration.' >&2
        exit 1
    }
    bashrc="$HOME/.bashrc"
    marker='# Codex TUI command'
    if ! rg -Fqx -- "$marker" "$bashrc"; then
        if rg -q '^[[:space:]]*alias[[:space:]]+codex=' "$bashrc"; then
            printf '%s\n' 'An existing Codex alias takes precedence. Review it before enabling Bash integration.' >&2
            exit 1
        fi
        temp=$(mktemp "$HOME/.bashrc.codex-tui.XXXXXXXX")
        trap 'rm -f -- "$temp"' EXIT
        cp --preserve=mode -- "$bashrc" "$temp"
        cat >> "$temp" <<'BASHRC'

# Codex TUI command
codex() {
    "$HOME/.local/bin/codex" "$@"
}
BASHRC
        bash -n "$temp"
        mv -fT -- "$temp" "$bashrc"
    fi
    printf '%s\n' 'Bash integration is enabled for new interactive shells.'
fi
