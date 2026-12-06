#!/bin/bash
# Capture a Codex binary's terminal output in tmux at several sizes.
# Usage: checks/visual.sh BINARY OUTPUT_DIR [--conversation]
# Startup captures need no model call. --conversation sends two short prompts in a
# disposable fixture repository (uses the signed-in subscription, a few small turns):
# one read-only command and one write that the read-only sandbox must refuse/escalate.
# Command-line -c overrides would force Codex's embedded mode, so the fixture is trusted
# through the normal prompt instead; config.toml is restored afterwards (see restore_config).
set -euo pipefail
[[ $# -ge 2 ]] || { printf '%s\n' 'Usage: visual.sh BINARY OUTPUT_DIR [--conversation]' >&2; exit 2; }
binary=$(readlink -f -- "$1")
out=$2
conversation=${3-}
[[ -x $binary ]] || { printf 'Not executable: %s\n' "$binary" >&2; exit 2; }
mkdir -p -- "$out"
socket="codex-visual-$$"
fixture=$(mktemp -d "${TMPDIR:-/tmp}/codex-visual.XXXXXXXX")
config="${CODEX_HOME:-$HOME/.codex}/config.toml"
config_before="$fixture.config-before"
[[ -f $config ]] && cp -p -- "$config" "$config_before"

# Codex records the fixture's trust decision and counts new-model notices in config.toml.
# Put the file back when those are the only changes; anything else is left and reported.
restore_config() {
    tmux -L "$socket" kill-server 2>/dev/null || :
    rm -rf -- "$fixture"
    [[ -f $config_before ]] || return 0
    if ! cmp -s -- "$config" "$config_before"; then
        if diff -- "$config_before" "$config" | grep -E '^[<>] ' | grep -Fvx -- "> [projects.\"$fixture\"]" |
            grep -Evq '^([<>] "[^"]+" = [0-9]+|> trust_level = "trusted"|> )$'; then
            printf 'NOTE: %s changed beyond the notice counter; left as is.\n' "$config" >&2
        else
            cp -p -- "$config_before" "$config"
        fi
    fi
    rm -f -- "$config_before"
}
trap restore_config EXIT

git -C "$fixture" init -q
printf '# Fixture\n\nHarmless capture fixture.\n' > "$fixture/README.md"
printf 'def add(a, b):\n    return a + b\n' > "$fixture/math_utils.py"
git -C "$fixture" add -A
git -C "$fixture" -c user.name=fixture -c user.email=fixture@localhost commit -qm fixture

args=(-s read-only -a on-request)

capture() {
    local name=$1
    tmux -L "$socket" capture-pane -p -t cap > "$out/$name.txt"
    tmux -L "$socket" capture-pane -p -e -t cap > "$out/$name.ansi"
}

wait_gone() {
    local pattern=$1 timeout=${2:-60} i
    for ((i = 0; i < timeout * 2; i++)); do
        tmux -L "$socket" capture-pane -p -t cap | grep -Eq -- "$pattern" || return 0
        sleep 0.5
    done
    return 1
}

wait_for() {
    local pattern=$1 timeout=${2:-60} i
    for ((i = 0; i < timeout * 2; i++)); do
        tmux -L "$socket" capture-pane -p -t cap | grep -Eq -- "$pattern" && return 0
        sleep 0.5
    done
    return 1
}

start() {
    local cols=$1 rows=$2
    tmux -L "$socket" kill-server 2>/dev/null || :
    # tmux runs a shell command string: quote every argument.
    tmux -L "$socket" new-session -d -s cap -x "$cols" -y "$rows" -c "$fixture" \
        -e TERM=xterm-256color -e COLORTERM=truecolor "$(printf '%q ' "$binary" "${args[@]}")"
    tmux -L "$socket" set -g window-size manual
    if wait_for 'Trust this folder|Ask Codex' 30 &&
        tmux -L "$socket" capture-pane -p -t cap | grep -q 'Trust this folder'; then
        sleep 1
        tmux -L "$socket" send-keys -t cap Enter
        wait_gone 'Trust this folder' 15 || printf '%s\n' 'Trust prompt did not close' >&2
    fi
    wait_for 'Ask Codex|❯|›' 30 || printf 'Prompt not seen at %sx%s\n' "$cols" "$rows" >&2
    wait_gone 'loading|Permissions unknown' 30 || printf 'Still loading at %sx%s\n' "$cols" "$rows" >&2
    sleep 1
}

for size in 60x20 100x30 160x45; do
    start "${size%x*}" "${size#*x}"
    capture "startup-$size"
done

# Live resize of one running session.
tmux -L "$socket" resize-window -t cap -x 72 -y 24
sleep 1
capture resize-100x30-to-72x24

send_prompt() {
    sleep 1
    tmux -L "$socket" send-keys -t cap -l "$1"
    sleep 0.5
    tmux -L "$socket" send-keys -t cap Enter
}

if [[ $conversation == --conversation ]]; then
    start 100 30
    send_prompt 'Run `ls` and `wc -l math_utils.py`, then reply with one short sentence.'
    wait_for 'Working|Thinking' 30 || :
    capture conversation-working
    wait_for 'Worked for' 120 || printf '%s\n' 'Turn did not finish' >&2
    wait_gone 'esc to interrupt' 60 || :
    capture conversation-tools
    send_prompt 'Create a file named note.txt containing hello. If it is blocked, request approval instead of using another approach.'
    wait_for 'Would you like|Yes, proceed' 180 || printf '%s\n' 'No approval prompt seen' >&2
    capture conversation-approval
    tmux -L "$socket" send-keys -t cap Escape
    wait_for 'canceled|interrupted' 30 || :
    capture conversation-denied
    if [[ -e $fixture/note.txt ]]; then
        printf '%s\n' 'FAIL note.txt exists after denial' | tee "$out/approval-result.txt" >&2
    else
        printf '%s\n' 'PASS denied write left no file' > "$out/approval-result.txt"
    fi
    tmux -L "$socket" send-keys -t cap M-.
    sleep 1.5
    capture effort-raised
    tmux -L "$socket" send-keys -t cap M-,
    sleep 1
    tmux -L "$socket" send-keys -t cap F4
    sleep 1
    tmux -L "$socket" send-keys -t cap Up
    sleep 0.3
    tmux -L "$socket" send-keys -t cap Up
    sleep 0.3
    tmux -L "$socket" send-keys -t cap Enter
    sleep 1.5
    capture activity-expanded
    tmux -L "$socket" send-keys -t cap Escape
    sleep 0.5
    tmux -L "$socket" send-keys -t cap C-c
    sleep 0.7
    tmux -L "$socket" send-keys -t cap C-c
    sleep 2
    tmux -L "$socket" kill-server 2>/dev/null || :
    tmux -L "$socket" new-session -d -s cap -x 100 -y 30 -c "$fixture" -e TERM=xterm-256color \
        -e COLORTERM=truecolor "$(printf '%q ' "$binary" resume --last "${args[@]}")"
    wait_for 'Ask Codex' 30 || :
    wait_gone 'loading' 30 || :
    sleep 1
    capture resumed
    (cd "$fixture" && timeout 180 "$binary" exec -s read-only 'Reply with exactly the word OK and nothing else.' \
        < /dev/null > "$out/exec.txt" 2> /dev/null) && printf 'exec exit=0\n' >> "$out/exec.txt" \
        || printf 'exec exit=%s\n' "$?" >> "$out/exec.txt"
fi
printf 'Captures in %s\n' "$out"
