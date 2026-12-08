#!/bin/bash
set -euo pipefail
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
export HOME="$fixture/home" XDG_DATA_HOME="$fixture/share" MISE_DATA_DIR="$fixture/mise"
unset SHELLMARGIN_DATA_DIR SHELLMARGIN_STOCK
bin="$HOME/.local/bin"
mkdir -p -- "$bin" "$HOME/.codex" "$fixture/foreign"
printf 'existing config\n' > "$HOME/.bashrc"
printf 'user configuration\n' > "$HOME/.codex/config.toml"
printf 'official command\n' > "$bin/codex"
chmod +x "$bin/codex"
ln -s -- "$fixture/foreign/nonexistent" "$bin/shellmargin-stock"
if "$project/install.sh" 2>"$fixture/error"; then
    exit 1
fi
grep -q 'Existing command' "$fixture/error"
[[ ! -e $bin/shellmargin && ! -e $XDG_DATA_HOME/shellmargin ]]
rm -- "$bin/shellmargin-stock"

"$project/install.sh"
"$project/install.sh"
for name in shellmargin shellmargin-stock shellmargin-update; do
    [[ $(readlink -- "$bin/$name") == "$project/bin/$name" ]]
done
"$project/install.sh" --uninstall
[[ ! -e $bin/shellmargin && ! -L $bin/shellmargin && ! -e $bin/shellmargin-stock && ! -e $bin/shellmargin-update ]]
[[ ! -e $XDG_DATA_HOME/shellmargin ]]
[[ $(< "$bin/codex") == 'official command' ]]
[[ $(< "$HOME/.codex/config.toml") == 'user configuration' ]]
[[ $(< "$HOME/.bashrc") == 'existing config' ]]

# Codex-TUI-era links, Bash function and state move to the new names.
rm -- "$bin/codex"
for name in codex codex-tui codex-stock codex-update codex-preview; do
    ln -s -- "$project/bin/$name" "$bin/$name"
done
legacy="$XDG_DATA_HOME/codex-tui"
mkdir -p -m 0700 -- "$legacy/releases" "$legacy/dev"
printf 'codex-tui-v1\n' > "$legacy/.codex-tui"
printf 'stock stock\n' > "$legacy/selection"
cat >> "$HOME/.bashrc" <<'BASHRC'
# Codex TUI command
codex() {
    "$HOME/.local/bin/codex" "$@"
}
BASHRC
"$project/install.sh"
for name in codex codex-tui codex-stock codex-update codex-preview; do
    [[ ! -L $bin/$name ]]
done
[[ $(< "$HOME/.bashrc") == 'existing config' ]]
state="$XDG_DATA_HOME/shellmargin"
[[ ! -e $legacy && -d $state/releases && ! -e $state/dev && ! -e $state/.codex-tui ]]
[[ $(< "$state/.shellmargin") == shellmargin-v1 && $(< "$state/selection") == 'stock stock' ]]
"$project/install.sh" --uninstall
[[ ! -e $state ]]

# Stale or unowned state symlinks must not direct cleanup.
mkdir -p -- "$XDG_DATA_HOME/other"
touch -- "$XDG_DATA_HOME/other/keep"
if SHELLMARGIN_DATA_DIR="$XDG_DATA_HOME/other" "$project/install.sh" --uninstall; then
    exit 1
fi
ln -s -- "$XDG_DATA_HOME/other" "$XDG_DATA_HOME/linked"
if SHELLMARGIN_DATA_DIR="$XDG_DATA_HOME/linked" "$project/install.sh" --uninstall; then
    exit 1
fi
[[ -f $XDG_DATA_HOME/other/keep ]]
printf '%s\n' 'PASS conflict detection, repeat install, legacy migration, uninstall and preservation of user files.'
