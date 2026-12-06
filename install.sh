#!/bin/bash
set -euo pipefail
umask 077

launcher=$(readlink -f -- "${BASH_SOURCE[0]}")
bin_dir="${launcher%/*}/bin"
source "$bin_dir/common"
destination="$HOME/.local/bin"
commands=(codex-tui codex-stock codex-update)
targets=(codex codex-stock codex-update)

case "${1-}" in
    -h|--help) printf '%s\n' 'Usage: ./install.sh [--uninstall]'; exit 0 ;;
    ''|--uninstall) [[ $# -le 1 ]] || die 'Usage: ./install.sh [--uninstall]' ;;
    --bash) die 'Shell integration is now manual. Run codex-tui or keep your existing launcher.' ;;
    *) die 'Usage: ./install.sh [--uninstall]' ;;
esac

require_commands awk find flock ln mktemp readlink sha256sum stat
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] || die 'This release targets Linux x86-64.'

owned_link() {
    [[ -L $destination/$1 && $(readlink -- "$destination/$1") == "$bin_dir/$2" ]]
}

remove_legacy_shell_block() {
    local bashrc="$HOME/.bashrc" marker='# Codex TUI command' line temp block actual
    [[ -f $bashrc ]] || return 0
    line=$(grep -nFx -- "$marker" "$bashrc") || return 0
    line=${line%%:*}
    block='# Codex TUI command
codex() {
    "$HOME/.local/bin/codex" "$@"
}'
    actual=$(sed -n "${line},$((line + 3))p" "$bashrc")
    if [[ $actual != "$block" || -L $bashrc || ! -O $bashrc ]] ||
        [[ $(grep -cFx -- "$marker" "$bashrc") != 1 ]]; then
        die 'Remove the modified legacy Codex TUI function from ~/.bashrc before uninstalling.'
    fi
    temp=$(mktemp -- "$HOME/.bashrc.codex-tui.XXXXXXXX")
    sed "${line},$((line + 3))d" "$bashrc" > "$temp"
    chmod --reference="$bashrc" -- "$temp"
    mv -fT -- "$temp" "$bashrc"
}

lock_state
if [[ ${1-} == --uninstall ]]; then
    if [[ -e $destination || -L $destination ]]; then
        owned_directory "$destination" || die "Unsafe command directory: $destination."
    fi
    if [[ -e $state_dir || -L $state_dir ]]; then
        managed_state || die "Refusing to remove unrecognized Codex TUI state: $state_dir."
    fi
    if owned_link codex codex; then
        remove_legacy_shell_block
    fi
    for index in "${!commands[@]}"; do
        name=${commands[index]}
        if owned_link "$name" "${targets[index]}"; then
            rm -- "$destination/$name"
        fi
    done
    for name in codex codex-preview; do
        if owned_link "$name" "$name"; then
            rm -- "$destination/$name"
        fi
    done
    if [[ -d $state_dir ]]; then
        shopt -s nullglob
        rm -rf --one-file-system -- "$state_dir"/{releases,stage,upstream.git,target,cargo,v8,logs,lock-reviews,preview,dev,selection,latest-stable,update.lock,.codex-tui} \
            "$state_dir"/{.upstream.*,lock-review.*,.selection.*,.latest-stable.*}
        if ! rmdir -- "$state_dir" 2>/dev/null; then
            printf 'Other files remain in %s.\n' "$state_dir"
        fi
    fi
    printf '%s\n' 'Codex TUI uninstalled. Open a new shell if you used legacy Bash integration.'
    exit 0
fi

mkdir -p -- "$destination"
owned_directory "$destination" || die "Unsafe command directory: $destination."
for index in "${!commands[@]}"; do
    name=${commands[index]}
    if [[ -e $destination/$name || -L $destination/$name ]] && ! owned_link "$name" "${targets[index]}"; then
        die "Existing command at $destination/$name. Move it aside before installing."
    fi
done
open_state
for index in "${!commands[@]}"; do
    name=${commands[index]}
    if ! owned_link "$name" "${targets[index]}"; then
        ln -sT -- "$bin_dir/${targets[index]}" "$destination/$name"
    fi
done
printf 'Commands installed in %s. Run codex-update to build and select the compact TUI.\n' "$destination"
if find_stock; then
    printf 'Stock Codex detected at %s.\n' "$stock_command"
else
    printf '%s\n' 'Install official Codex separately to use codex-stock.'
fi
