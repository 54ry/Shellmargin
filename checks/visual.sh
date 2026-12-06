#!/bin/bash
# Capture the TUI in a private tmux server and a disposable Codex home.
# Usage: checks/visual.sh BINARY OUTPUT_DIR [--conversation]
# Requires bwrap and the existing Codex sign-in in the Linux desktop keyring.
set -euo pipefail
if [[ $# -lt 2 || $# -gt 3 || ( $# == 3 && $3 != --conversation ) ]]; then
    printf 'Usage: %s BINARY OUTPUT_DIR [--conversation]\n' "$0" >&2
    exit 2
fi

binary=$(readlink -f -- "$1")
[[ -x $binary ]] || { printf 'Not executable: %s\n' "$binary" >&2; exit 2; }
mkdir -p -- "$2"
out=$(realpath -- "$2")
codex_home=$(realpath -e -- "${CODEX_HOME:-$HOME/.codex}")
scratch=$(mktemp -d)
fixture="$scratch/demo"
socket="$scratch/tmux.sock"

tmux_demo() { tmux -S "$socket" -f /dev/null "$@"; }
cleanup() {
    tmux_demo kill-server 2>/dev/null || :
    rm -rf -- "$scratch"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

mkdir -m 700 -- "$scratch/home" "$fixture"
printf 'cli_auth_credentials_store = "keyring"\n[projects."%s"]\ntrust_level = "trusted"\n' \
    "$fixture" > "$scratch/home/config.toml"

# The Linux keyring uses the canonical home path as its lookup key. A private
# mount preserves that key while keeping config, daemon state and sessions apart.
# --no-daemon additionally forces a local in-process server for every TUI run.
isolated=(bwrap --bind / / --dev /dev --bind "$scratch/home" "$codex_home" --setenv CODEX_HOME "$codex_home" -- "$binary")
"${isolated[@]}" login status
git -C "$fixture" init -q
printf 'def add(a, b):\n    return a - b\n' > "$fixture/math_utils.py"
git -C "$fixture" add math_utils.py
git -C "$fixture" -c user.name=Demo -c user.email=demo@example.invalid commit -qm fixture

require_pane() {
    [[ $(tmux_demo display-message -t "$pane" -p '#{pane_id} #{pane_pid} #{pane_dead}') == "$pane $pane_pid 0" ]]
}

start() {
    local cols=$1 rows=$2
    shift 2
    tmux_demo kill-server 2>/dev/null || :
    read -r pane pane_pid < <(tmux_demo new-session -d -P -F '#{pane_id} #{pane_pid}' \
        -s visual -x "$cols" -y "$rows" -c "$fixture" -e COLORTERM=truecolor \
        "${isolated[@]}" --no-daemon -C "$fixture" "$@")
    require_pane
    tmux_demo set-option -w -t visual:0 window-size manual
}

wait_for() {
    local pattern=$1 timeout=$2 screen i
    for ((i = 0; i < timeout; i++)); do
        require_pane || return 1
        screen=$(tmux_demo capture-pane -p -t "$pane")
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
    tmux_demo capture-pane -p -t "$pane" > "$out/$1.txt"
    tmux_demo capture-pane -p -e -t "$pane" > "$out/$1.ansi"
}

for size in 60x20 100x30 160x45; do
    start "${size%x*}" "${size#*x}" -s read-only -a on-request
    wait_for 'Ask Codex|for shortcuts' 30
    capture "startup-$size"
done
start 100 30 -s read-only -a on-request
wait_for 'Ask Codex|for shortcuts' 30
tmux_demo resize-window -t visual:0 -x 72 -y 24
sleep 1
capture resize-100x30-to-72x24

if [[ ${3-} == --conversation ]]; then
    start 120 40 -s workspace-write -a on-request \
        'Fix the calculator in math_utils.py. Run python3 -m py_compile math_utils.py and give a short summary.'
    wait_for 'Worked for' 120
    capture conversation-tools
    git -C "$fixture" diff --exit-code -- math_utils.py > "$out/math-utils.diff" && {
        printf 'Expected a real edit in the demo repository.\n' >&2
        exit 1
    }
    rg -q '^\+    return a \+ b$' "$out/math-utils.diff"

    start 120 40 resume --last -s read-only -a on-request
    wait_for 'Fix the calculator' 30
    capture resumed

    start 120 35 -s read-only -a on-request \
        'Request approval to run printf hello > review.txt in this read-only project. Do not use a workaround.'
    wait_for 'Would you like to run|Yes, proceed' 120
    capture conversation-approval
    require_pane
    tmux_demo send-keys -t "$pane" Escape
    wait_for 'Conversation interrupted|denied|canceled' 30
    capture conversation-denied
    [[ ! -e "$fixture/review.txt" ]]
    printf 'PASS denied write left no file\n' > "$out/approval-result.txt"
fi

printf 'Captures in %s\n' "$out"
