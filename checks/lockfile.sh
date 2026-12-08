#!/bin/bash
set -euo pipefail
project_source=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
fixture=$(mktemp -d /tmp/shellmargin-lockfile.XXXXXXXX)
trap 'rm -rf -- "$fixture"' EXIT

project="$fixture/project"
worktree="$fixture/source"
stage="$fixture/stage"
state_dir="$fixture/state"
log_file="$fixture/log"
mkdir -p -- "$project/lockfiles" "$worktree/codex-rs/src" "$stage"

upstream_git() { git -c core.hooksPath=/dev/null "$@"; }
cargo_run() {
    shift
    # The fixture has no remote dependencies and never uses the network.
    (cd -- "$worktree/codex-rs" && CARGO_HOME="$fixture/cargo" CARGO_NET_OFFLINE=true cargo "$@")
}
export SHELLMARGIN_DATA_DIR="$state_dir"
source "$project_source/bin/common"
source "$project_source/bin/lockfile"
open_state

cat > "$worktree/codex-rs/Cargo.toml" <<'TOML'
[workspace]
members = ["."]
resolver = "2"

[workspace.package]
version = "0.0.0"

[package]
name = "fixture"
version.workspace = true
edition = "2024"
TOML
touch "$worktree/codex-rs/src/lib.rs"
cargo_run stock generate-lockfile
sed -i 's/0\.0\.0/0.174.0/' "$worktree/codex-rs/Cargo.toml"
upstream_git -C "$worktree" init --quiet --template=
upstream_git -C "$worktree" add -- .
upstream_git -C "$worktree" -c user.name=Fixture -c user.email=fixture@localhost commit --quiet -m 'Tagged workspace'
commit=$(upstream_git -C "$worktree" rev-parse HEAD)

use_reviewed_lockfile
if (check_locked_resolution) > "$fixture/stale" 2>&1; then
    die 'A stale upstream lockfile was accepted without review.'
fi
rg -Fq 'run shellmargin-update --review-lockfile' "$fixture/stale"
upstream_git -C "$worktree" diff --exit-code

write_lockfile_review
reviews=("$state_dir"/lock-reviews/"$commit".*)
[[ ${#reviews[@]} == 1 ]]
[[ ! -e "$project/lockfiles/$commit.patch" ]]
approved="${reviews[0]}"
upstream_git -C "$worktree" restore --worktree -- "$lockfile_path"
cp -- "$approved/$commit.patch" "$approved/$commit.sha256" "$project/lockfiles/"

use_reviewed_lockfile
[[ $lockfile_origin == reviewed ]]
check_locked_resolution
rg -Fq 'version = "0.174.0"' "$worktree/$lockfile_path"
printf '\n' >> "$worktree/$lockfile_path"
if (verify_frozen_lockfile) > "$fixture/changed" 2>&1; then
    die 'A changed lockfile passed the frozen hash check.'
fi
rg -Fq 'Cargo.lock no longer matches' "$fixture/changed"
upstream_git -C "$worktree" restore --source=HEAD --staged --worktree -- "$lockfile_path"

# Even a patch with the correct lockfile content and hashes may change no other path.
printf 'pub fn changed() {}\n' > "$worktree/codex-rs/src/lib.rs"
upstream_git -C "$worktree" diff -- codex-rs/src/lib.rs >> "$project/lockfiles/$commit.patch"
upstream_git -C "$worktree" restore --worktree -- codex-rs/src/lib.rs
if (use_reviewed_lockfile) > "$fixture/outside" 2>&1; then
    die 'A lockfile review that also changed source code passed the scope check.'
fi
rg -Fq 'must modify only the regular workspace lockfile' "$fixture/outside"
printf '%s\n' 'PASS stale lock rejection, review-only generation, reviewed replay, hash check, and review scope.'
