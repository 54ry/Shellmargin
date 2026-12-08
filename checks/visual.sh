#!/bin/bash
# Capture startup, resize and draft rendering without a user profile or network.
set -euo pipefail
if [[ $# != 2 ]]; then
    printf 'Usage: %s BINARY NEW_OUTPUT_DIR\n' "$0" >&2
    exit 2
fi

for tool in tmux unshare rg; do
    command -v "$tool" >/dev/null || { printf 'Required tool: %s\n' "$tool" >&2; exit 2; }
done
binary=$(realpath -e -- "$1")
[[ -f $binary && -x $binary ]] || { printf 'Not executable: %s\n' "$binary" >&2; exit 2; }
namespace=(unshare --user --map-current-user --net --)
"${namespace[@]}" true || {
    printf 'The visual check requires unprivileged user and network namespaces.\n' >&2
    exit 2
}

umask 077
scratch=$(mktemp -d /tmp/shellmargin-visual.XXXXXXXX)
socket="$scratch/tmux.sock"
fixture="$scratch/project"
home="$scratch/home"
codex_home="$home/.codex"
clean=(env -i HOME="$home" CODEX_HOME="$codex_home" TMPDIR="$scratch/tmp" PATH=/usr/bin:/bin LANG=C.UTF-8 SHELL=/bin/bash)
tmux_binary=$(command -v tmux)
tmux_demo() { "${clean[@]}" "$tmux_binary" -u -S "$socket" -f /dev/null "$@"; }

cleanup() {
    tmux_demo -N kill-server 2>/dev/null || :
    rm -rf -- "$scratch"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

mkdir -- "$fixture" "$home" "$codex_home" "$scratch/tmp"
mkdir -- "$2"
out=$(realpath -- "$2")
cat > "$codex_home/config.toml" <<CONFIG
cli_auth_credentials_store = "file"
check_for_update_on_startup = false
analytics.enabled = false

[projects."$fixture"]
trust_level = "trusted"
CONFIG
printf '%s\n' '{"OPENAI_API_KEY":"visual-test","tokens":null,"last_refresh":null}' > "$codex_home/auth.json"

require_pane() {
    [[ $(tmux_demo -N display-message -t "$pane" -p '#{pane_id} #{pane_pid} #{pane_dead}') == "$pane $pane_pid 0" ]]
}

start() {
    tmux_demo -N kill-server 2>/dev/null || :
    read -r pane pane_pid < <(tmux_demo new-session -d -P -F '#{pane_id} #{pane_pid}' \
        -x "$1" -y "$2" -c "$fixture" -e COLORTERM=truecolor -- \
        "${namespace[@]}" "$binary" --no-daemon -C "$fixture" -s read-only -a on-request)
    require_pane
    tmux_demo -N set-option -w -t "$pane" window-size manual
}

wait_for() {
    local pattern=$1 i screen
    for ((i = 0; i < 30; i++)); do
        require_pane || { printf 'The visual check pane exited.\n' >&2; return 1; }
        screen=$(tmux_demo -N capture-pane -p -t "$pane")
        if rg -q -- "$pattern" <<< "$screen"; then
            return 0
        fi
        sleep 1
    done
    printf 'Timed out waiting for %s\n' "$pattern" >&2
    return 1
}

capture() {
    require_pane
    tmux_demo -N capture-pane -p -t "$pane" > "$out/$1.txt"
    tmux_demo -N capture-pane -pe -t "$pane" > "$out/$1.ansi"
}

for size in 60x20 100x30 160x45; do
    start "${size%x*}" "${size#*x}"
    wait_for 'Ask Codex|for shortcuts'
    capture "startup-$size"
done

printf 'first draft line: λ\nsecond draft line: 漢字\n' > "$scratch/draft"
require_pane
tmux_demo -N load-buffer -b draft "$scratch/draft"
tmux_demo -N paste-buffer -p -d -b draft -t "$pane"
wait_for 'second draft line: 漢字'
tmux_demo -N resize-window -t "$pane" -x 60 -y 20
[[ $(tmux_demo -N display-message -t "$pane" -p '#{pane_width}x#{pane_height}') == 60x20 ]]
wait_for 'first draft line: λ'
wait_for 'second draft line: 漢字'
capture resize-unicode-draft

printf 'Captures in %s\n' "$out"
