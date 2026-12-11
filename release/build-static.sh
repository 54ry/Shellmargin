#!/bin/bash
# Builds the prebuilt bundle: the same pinned source, reviewed lockfile and patches as
# shellmargin-update, compiled for x86_64-unknown-linux-musl so the executables are static
# and run on any x86-64 Linux distribution.
#
# Usage: release/build-static.sh UPSTREAM_WORKTREE OUTPUT_DIR
#
# UPSTREAM_WORKTREE is a clean checkout of the pinned commit. The musl toolchain must already
# be configured by upstream's own .github/scripts/install-musl-build-tools.sh from that
# checkout, as the binary workflow does. OUTPUT_DIR receives bundle/ and build-id.
set -euo pipefail
umask 022
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
bin_dir="$project/bin"
source "$bin_dir/common"
source "$bin_dir/lockfile"
source "$bin_dir/upstream"

worktree=$(realpath -e -- "${1:?Supply the upstream worktree.}")
output=${2:?Supply the output directory.}
target=x86_64-unknown-linux-musl
require_commands cargo curl git readelf rustup sha256sum strip
[[ $(git -C "$worktree" rev-parse HEAD) == "$upstream_commit" ]] || die 'The worktree is not at the pinned upstream commit.'
[[ -n ${CC:-} && -n ${CARGO_TARGET_X86_64_UNKNOWN_LINUX_MUSL_LINKER:-} ]] \
    || die 'Configure the musl toolchain with upstream install-musl-build-tools.sh first.'
mkdir -p -- "$output"
output=$(realpath -e -- "$output")
[[ -z $(find "$output" -mindepth 1 -print -quit) ]] || die "The output directory is not empty: $output."

# The reviewed lockfile and patch series, with the same scope checks as the updater.
bash "$project/checks/patches" "$worktree"
lockfile_digest=$(file_digest "$worktree/$lockfile_path")
id=$(build_id_for "$upstream_version" "$upstream_commit" "$lockfile_digest")
printf 'Build ID %s\n' "$id"

toolchain=$(sed -nE 's/^channel[[:blank:]]*=[[:blank:]]*"([0-9]+\.[0-9]+\.[0-9]+)"[[:blank:]]*$/\1/p' \
    "$worktree/codex-rs/rust-toolchain.toml")
[[ $toolchain =~ $version_pattern ]] || die 'No pinned toolchain.'
rustup toolchain install "$toolchain" --profile minimal --target "$target" --no-self-update

# The V8 archive for the target, pinned by the release's trusted checksum files, as in
# shellmargin-update and upstream's setup-rusty-v8 action.
v8_version=$(awk '$0 == "name = \"v8\"" {getline; if ($1 == "version") {gsub(/"/, "", $3); print $3; exit}}' \
    "$worktree/$lockfile_path")
[[ $v8_version =~ $version_pattern ]] || die 'No v8 crate in the lockfile.'
v8_dir="$output/v8"
mkdir -p -- "$v8_dir"
profile=ptrcomp_sandbox_release
archive="librusty_v8_${profile}_${target}.a.gz"
binding="src_binding_${profile}_${target}.rs"
manifest="rusty_v8_${profile}_${target}.sha256"
for name in "$manifest" "$archive" "$binding"; do
    expected=$(awk -v f="$name" '$2 == f {print $1}' \
        "$worktree/third_party/v8/rusty_v8_${v8_version//./_}_release_manifests.sha256" \
        "$worktree/third_party/v8/rusty_v8_${v8_version//./_}.sha256" | sort -u)
    [[ $expected =~ ^[a-f0-9]{64}$ ]] || die "No single trusted checksum for $name."
    curl --disable --proto '=https' --tlsv1.2 --fail --silent --show-error --location --retry 3 \
        -o "$v8_dir/$name" -- "https://github.com/openai/codex/releases/download/rusty-v8-v$v8_version/$name"
    [[ $(file_digest "$v8_dir/$name") == "$expected" ]] || die "Checksum mismatch for $name."
done
(cd "$v8_dir" && tr -d '\r' < "$manifest" | sha256sum --check --strict --quiet -)

printf 'Building %s for %s\n' "$upstream_version" "$target"
(
    cd "$worktree/codex-rs"
    export CODEX_TUI_COMPACT=1 CARGO_INCREMENTAL=0 CARGO_TERM_PROGRESS_WHEN=never INSTA_UPDATE=no
    export RUSTY_V8_ARCHIVE="$v8_dir/$archive" RUSTY_V8_SRC_BINDING_PATH="$v8_dir/$binding"
    RUSTY_V8_ARCHIVE_SHA256=$(file_digest "$v8_dir/$archive")
    export RUSTY_V8_ARCHIVE_SHA256
    rustup run "$toolchain" cargo build --locked --release --target "$target" \
        -p codex-cli --bin codex \
        -p codex-exec-server-cli --bin codex-exec-server \
        -p codex-code-mode-host --bin codex-code-mode-host
)
[[ $(file_digest "$worktree/$lockfile_path") == "$lockfile_digest" ]] || die 'Cargo changed the lockfile.'
git -C "$worktree" diff --exit-code -- . ":(exclude)$lockfile_path" > /dev/null || die 'The build changed tracked files.'

bundle="$output/bundle"
mkdir -- "$bundle"
for executable in codex "${runtime_helpers[@]}"; do
    install -m 0755 -- "$worktree/codex-rs/target/$target/release/$executable" "$bundle/$executable"
    strip --strip-debug -- "$bundle/$executable"
    # Static: no program interpreter and no shared library dependencies.
    ! readelf --program-headers -- "$bundle/$executable" | grep -q 'Requesting program interpreter' &&
        ! readelf --dynamic -- "$bundle/$executable" | grep -q '(NEEDED)' \
        || die "$executable is not statically linked."
done
smoke_home=$(mktemp -d)
smoke() { env -i HOME="$smoke_home" PATH=/usr/bin:/bin "$bundle/$1" "${@:2}"; }
[[ $(smoke codex --version) == "codex-cli $upstream_version" ]] || die 'Unexpected codex version.'
[[ $(smoke codex-exec-server --version) == "codex-exec-server $upstream_version" ]] || die 'Unexpected exec-server version.'
smoke codex-code-mode-host --help > /dev/null
for command in exec resume mcp plugin; do
    smoke codex "$command" --help > /dev/null
done
rm -rf -- "$smoke_home"
{
    printf 'result=passed\nbinary_sha256=%s\n' "$(file_digest "$bundle/codex")"
    for helper in "${runtime_helpers[@]}"; do
        printf 'helper_sha256_%s=%s\n' "$helper" "$(file_digest "$bundle/$helper")"
    done
    printf 'origin=prebuilt\ntarget=%s\nbuild_id=%s\nlockfile_sha256=%s\n' "$target" "$id" "$lockfile_digest"
} > "$bundle/verified"
printf '%s\n' "$id" > "$output/build-id"
printf '%s\n' "$lockfile_digest" > "$output/lockfile-sha256"
printf 'Built %s in %s\n' "$id" "$bundle"
