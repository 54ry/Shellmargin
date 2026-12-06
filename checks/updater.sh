#!/bin/bash
# Regression checks for codex-update fixes made on 2026-12-06.
set -euo pipefail
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
updater="$project/bin/codex-update"
fail() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

bash -n "$updater"

# Git must never start a pager: env -i leaves TERM unset and less then prompts
# "WARNING: terminal is not fully functional".
grep -q 'git --no-pager' "$updater" || fail 'upstream_git lacks --no-pager'
grep -q 'GIT_PAGER=cat' "$updater" || fail 'upstream_git lacks GIT_PAGER=cat'

# Upstream CI runs tests with an 8 MiB minimum stack; without it a debug-build TUI
# test overflows and aborts the whole suite ([local update log], 2026-12-05).
grep -q 'RUST_MIN_STACK=8388608' "$updater" || fail 'cargo_run lacks RUST_MIN_STACK'

# Builds stay on persistent storage, never tmpfs /tmp.
grep -q 'stage="$state_dir/stage"' "$updater" || fail 'stage is not under the state directory'

# Test TMPDIR: disk-backed and outside $HOME (snapshots substitute temp project paths).
grep -q 'test_tmp=$(mktemp -d /var/tmp/codex-refined.XXXXXXXX)' "$updater" || fail 'test TMPDIR is not under /var/tmp'
grep -q 'TMPDIR="$test_tmp"' "$updater" || fail 'cargo_run does not use the test TMPDIR'
grep -Fxq '    sandbox_test_tmp=$(mktemp -d /tmp/codex-refined.XXXXXXXX)' "$updater" || fail 'sandbox fixtures are not under /tmp'
grep -Fxq '    test_tmp="$sandbox_test_tmp" cargo_test stock --locked -p codex-linux-sandbox' "$updater" || fail 'sandbox tests do not use their own TMPDIR'

# Cargo must not inherit the terminal.
grep -q ') < /dev/null 2>&1 | tee' "$updater" || fail 'cargo_run does not detach stdin'

# V8 comes from upstream's checksum-pinned release assets.
grep -q 'RUSTY_V8_ARCHIVE_SHA256=' "$updater" || fail 'V8 archive is not pinned'
grep -q '_release_manifests.sha256' "$updater" || fail 'V8 manifest is not checked against the release tree'

# The isolated-retry parser extracts exactly the failed test names from libtest output.
sample=$(mktemp)
trap 'rm -f -- "$sample"' EXIT
cat > "$sample" <<'OUT'
test a::ok_one ... ok
test a::b::fails_one ... FAILED

failures:

---- a::b::fails_one stdout ----
thread 'a::b::fails_one' panicked at x.rs:1:1:
    indented panic detail that is not a test name: yes

failures:
    a::b::fails_one
    z::fails_two

test result: FAILED. 1 passed; 2 failed; 0 ignored; 0 measured; 0 filtered out
OUT
parsed=$(sed -n '/^failures:$/,/^test result:/p' "$sample" |
    sed -nE 's/^    ([A-Za-z0-9_:]+)$/\1/p' | LC_ALL=C sort -u | tr '\n' ' ')
[[ $parsed == 'a::b::fails_one z::fails_two ' ]] || fail "retry parser returned: $parsed"
grep -Fq "sed -nE 's/^    ([A-Za-z0-9_:]+)\$/\\1/p'" "$updater" || fail 'updater parser differs from the tested one'

# The scope allowlist and the reviewed path list agree.
allow=$(sed -n '/^check_scope()/,/^}/p' "$updater" | grep -oE 'codex-rs/tui/src/[^|)]+' | LC_ALL=C sort)
[[ $allow == "$(LC_ALL=C sort "$project/patches/paths")" ]] || fail 'scope allowlist differs from patches/paths'

printf '%s\n' 'PASS pager, stack size, persistent stage, stdin, pinned V8, retry parser, scope list'
