#!/bin/bash
set -euo pipefail
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
export HOME="$fixture/home" XDG_DATA_HOME="$fixture/share" MISE_DATA_DIR="$fixture/mise"
unset CODEX_TUI_DATA_DIR CODEX_TUI_STOCK
bin="$HOME/.local/bin"
mkdir -p -- "$bin" "$HOME/.codex" "$fixture/foreign"
printf 'existing config\n' > "$HOME/.bashrc"
printf 'user configuration\n' > "$HOME/.codex/config.toml"
printf 'official command\n' > "$bin/codex"
chmod +x "$bin/codex"
ln -s -- "$fixture/foreign/nonexistent" "$bin/codex-stock"
if "$project/install.sh" 2>"$fixture/error"; then
    exit 1
fi
grep -q 'Existing command' "$fixture/error"
[[ ! -e $bin/codex-tui && ! -e $XDG_DATA_HOME/codex-tui ]]
rm -- "$bin/codex-stock"

"$project/install.sh"
"$project/install.sh"
[[ $(readlink -- "$bin/codex-tui") == "$project/bin/codex" ]]
[[ $(< "$bin/codex") == 'official command' ]]
[[ $(< "$HOME/.bashrc") == 'existing config' ]]
"$project/install.sh" --uninstall
[[ ! -e $bin/codex-tui && ! -L $bin/codex-tui && ! -e $bin/codex-stock && ! -e $bin/codex-update ]]
[[ ! -e $XDG_DATA_HOME/codex-tui ]]
[[ $(< "$bin/codex") == 'official command' ]]
[[ $(< "$HOME/.codex/config.toml") == 'user configuration' ]]
[[ $(< "$HOME/.bashrc") == 'existing config' ]]

# Pre-v0.1 layouts retain their command and state on install.
rm -- "$bin/codex"
ln -s -- "$project/bin/codex" "$bin/codex"
ln -s -- "$project/bin/codex-preview" "$bin/codex-preview"
mkdir -p -- "$XDG_DATA_HOME/codex-tui/releases"
touch -- "$XDG_DATA_HOME/codex-tui/update.lock"
touch -- "$XDG_DATA_HOME/codex-tui/unrelated"
cat >> "$HOME/.bashrc" <<'BASHRC'
# Codex TUI command
codex() {
    "$HOME/.local/bin/codex" "$@"
}
BASHRC
"$project/install.sh"
[[ -L $bin/codex && -L $bin/codex-preview ]]
"$project/install.sh" --uninstall
[[ ! -L $bin/codex && ! -L $bin/codex-preview ]]
[[ $(< "$HOME/.bashrc") == 'existing config' ]]
[[ -f $XDG_DATA_HOME/codex-tui/unrelated ]]

# Stale or unowned state symlinks must not direct cleanup.
mkdir -p -- "$XDG_DATA_HOME/other"
touch -- "$XDG_DATA_HOME/other/keep"
if CODEX_TUI_DATA_DIR="$XDG_DATA_HOME/other" "$project/install.sh" --uninstall; then
    exit 1
fi
ln -s -- "$XDG_DATA_HOME/other" "$XDG_DATA_HOME/linked"
if CODEX_TUI_DATA_DIR="$XDG_DATA_HOME/linked" "$project/install.sh" --uninstall; then
    exit 1
fi
[[ -f $XDG_DATA_HOME/other/keep ]]
printf '%s\n' 'PASS conflict detection, repeat install, legacy migration, uninstall and preservation of user files.'
