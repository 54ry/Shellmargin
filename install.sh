#!/bin/bash
set -euo pipefail
umask 077

launcher=$(readlink -f -- "${BASH_SOURCE[0]}")
bin_dir="${launcher%/*}/bin"
source "$bin_dir/common"
destination="$HOME/.local/bin"
commands=(shellmargin shellmargin-stock shellmargin-update)
legacy_commands=(codex codex-tui codex-stock codex-update codex-preview)

usage='Usage: ./install.sh [--uninstall]'
case "${1-}" in
    -h|--help) printf '%s\n' "$usage"; exit 0 ;;
    ''|--uninstall) [[ $# -le 1 ]] || die "$usage" ;;
    *) die "$usage" ;;
esac

require_commands awk find flock ln mktemp readlink sha256sum stat
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] || die 'This release targets Linux x86-64.'

owned_link() { [[ -L $destination/$1 && $(readlink -- "$destination/$1") == "$bin_dir/$1" ]]; }

# Earlier versions linked codex-tui and friends here and added a Bash function for `codex`.
remove_legacy() {
    local name bashrc="$HOME/.bashrc" marker='# Codex TUI command' line temp
    local block=$'# Codex TUI command\ncodex() {\n    "$HOME/.local/bin/codex" "$@"\n}'
    for name in "${legacy_commands[@]}"; do
        if [[ -L $destination/$name && $(readlink -- "$destination/$name") == "$bin_dir/"* ]]; then
            rm -- "$destination/$name"
        fi
    done
    [[ -f $bashrc && ! -L $bashrc && -O $bashrc ]] || return 0
    line=$(grep -nFx -- "$marker" "$bashrc") || return 0
    line=${line%%:*}
    if [[ $(sed -n "${line},$((line + 3))p" "$bashrc") == "$block" ]]; then
        temp=$(mktemp -- "$HOME/.bashrc.shellmargin.XXXXXXXX")
        sed "${line},$((line + 3))d" "$bashrc" > "$temp"
        chmod --reference="$bashrc" -- "$temp"
        mv -fT -- "$temp" "$bashrc"
        printf '%s\n' 'Removed the old codex() function from ~/.bashrc. Open a new shell.'
    fi
}

# Earlier versions kept their state in ~/.local/share/codex-tui.
migrate_state() {
    local legacy="$data_parent/codex-tui"
    [[ -z ${SHELLMARGIN_DATA_DIR:-} && ! -e $state_dir && ! -L $state_dir ]] || return 0
    owned_directory "$legacy" && [[ -f $legacy/selection || -f $legacy/.codex-tui ]] || return 0
    mv -T -- "$legacy" "$state_dir"
    rm -rf -- "$state_dir"/{.codex-tui,browser-driver,preview,dev,stage}
    write_state .shellmargin shellmargin-v1
    printf 'Moved build state to %s.\n' "$state_dir"
}

lock_state
if [[ ${1-} == --uninstall ]]; then
    if [[ -e $state_dir || -L $state_dir ]]; then
        managed_state || die "Refusing to remove unrecognized Shellmargin state: $state_dir."
    fi
    for name in "${commands[@]}"; do
        if owned_link "$name"; then
            rm -- "$destination/$name"
        fi
    done
    remove_legacy
    if [[ -d $state_dir ]]; then
        rm -rf --one-file-system -- "$state_dir"
    fi
    printf '%s\n' 'Shellmargin uninstalled. Codex configuration, login and sessions are unchanged.'
    exit 0
fi

mkdir -p -- "$destination"
owned_directory "$destination" || die "Unsafe command directory: $destination."
for name in "${commands[@]}"; do
    if [[ -e $destination/$name || -L $destination/$name ]] && ! owned_link "$name"; then
        die "Existing command at $destination/$name. Move it aside before installing."
    fi
done
remove_legacy
migrate_state
open_state
for name in "${commands[@]}"; do
    owned_link "$name" || ln -sT -- "$bin_dir/$name" "$destination/$name"
done
printf 'Commands installed in %s. Run shellmargin-update to install the compact TUI.\n' "$destination"
if find_stock; then
    printf 'Stock Codex detected at %s.\n' "$stock_command"
else
    printf '%s\n' 'Install official Codex separately to use shellmargin-stock.'
fi
