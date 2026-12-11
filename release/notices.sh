#!/bin/bash
# Writes THIRD_PARTY_NOTICES.txt for the prebuilt bundle and fails if any linked
# dependency has a license outside release/deny.toml.
#
# Usage: release/notices.sh UPSTREAM_WORKTREE OUTPUT [LABEL=LICENSE_FILE ...]
#
# UPSTREAM_WORKTREE is the pinned Codex checkout with the reviewed lockfile applied.
# LABEL=LICENSE_FILE adds a native input that is not a crate, such as the static musl
# C library or libcap. Needs cargo-about (built with --features cli), cargo-deny, jq
# and the toolchain from rust-toolchain.toml; CARGO_HOME may point at a shared cache.
set -euo pipefail
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
bin_dir="$project/bin"
source "$bin_dir/common"
source "$bin_dir/upstream"

worktree=$(realpath -e -- "${1:?Supply the upstream worktree.}")
output=${2:?Supply the output file.}
shift 2
target=x86_64-unknown-linux-musl
# The packages whose binaries the bundle ships: codex, codex-exec-server, codex-code-mode-host.
packages=(cli exec-server-cli code-mode-host)
require_commands cargo-about cargo-deny jq rustup sha256sum
[[ $(git -C "$worktree" rev-parse HEAD) == "$upstream_commit" ]] || die 'The worktree is not at the pinned upstream commit.'
toolchain=$(sed -nE 's/^channel[[:blank:]]*=[[:blank:]]*"([0-9.]+)"[[:blank:]]*$/\1/p' "$worktree/codex-rs/rust-toolchain.toml")
[[ $toolchain =~ $version_pattern ]] || die 'No pinned toolchain.'
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cargo() { rustup run "$toolchain" cargo "$@"; }

for package in "${packages[@]}"; do
    manifest="$worktree/codex-rs/$package/Cargo.toml"
    cargo deny --manifest-path "$manifest" --locked --config "$project/release/deny.toml" \
        check --hide-inclusion-graph licenses 2> "$work/deny-$package.log" || {
        cat "$work/deny-$package.log" >&2
        die "cargo-deny rejected a license in the $package dependency graph."
    }
    rustup run "$toolchain" cargo-about generate --format json --fail --locked \
        -c "$project/release/about.toml" -m "$manifest" -o "$work/about-$package.json" \
        2> "$work/about-$package.log" || {
        cat "$work/about-$package.log" >&2
        die "cargo-about could not resolve every license for $package."
    }
done
cargo metadata --locked --format-version 1 --filter-platform "$target" \
    --manifest-path "$worktree/codex-rs/Cargo.toml" > "$work/metadata.json"

# Crates linked into any shipped binary, and where Cargo unpacked each one.
jq -rs '[.[].licenses[].used_by[].crate | "\(.name) \(.version)"] | unique[]' \
    "$work"/about-*.json > "$work/crates"
jq -r '.packages[] | "\(.name) \(.version) \(.manifest_path)"' "$work/metadata.json" |
    awk 'NR == FNR {want[$1 " " $2] = 1; next} ($1 " " $2) in want {sub(/\/Cargo.toml$/, "", $3); print $1, $2, $3}' \
        "$work/crates" - | LC_ALL=C sort -u > "$work/crate-dirs"
[[ $(wc -l < "$work/crate-dirs") -ge $(wc -l < "$work/crates") ]] || die 'A linked crate has no unpacked source.'
# openssl-sys builds OpenSSL from openssl-src (a build dependency) for musl targets.
jq -r '.packages[] | select(.name == "openssl-src") | "\(.name) \(.version) \(.manifest_path | sub("/Cargo.toml$"; ""))"' \
    "$work/metadata.json" >> "$work/crate-dirs"

rule() { printf '\n%s\n%s\n\n' "$1" "$(printf '=%.0s' {1..78})"; }
license_files() {
    # Bundled C and C++ sources keep their own license files below the crate root.
    # Build tools, tests and documentation are not linked in.
    # The crate's own root license is already in part 1.
    find "$1" -mindepth 1 -maxdepth 5 \
        \( -name test -o -name tests -o -name testdata -o -name doc -o -name docs -o -name examples \
           -o -name benches -o -name buildtools -o -name jinja2 -o -name markupsafe -o -name colorama \
           -o -name mold -o -name scripts -o -name perl -o -name apple_apsl -o -name .git \) -prune -o \
        -type f -path "$1/*/*" \
        \( -iname 'LICENSE' -o -iname 'LICENSE[-._]*' -o -iname 'LICENCE' -o -iname 'LICENCE[-._]*' \
           -o -iname 'COPYING' -o -iname 'COPYING.*' -o -iname 'COPYRIGHT' -o -iname 'COPYRIGHT.*' \
           -o -iname 'NOTICE' -o -iname 'NOTICE.*' \) \
        ! -iname '*.html' ! -iname '*.py' ! -iname '*.pm' ! -iname '*.c' ! -iname '*.cc' ! -iname '*.h' \
        -print | LC_ALL=C sort
}

{
    printf '%s\n' "Third-party notices for the Shellmargin prebuilt bundle" \
        "Codex $upstream_version ($upstream_commit), $target" '' \
        'codex, codex-exec-server and codex-code-mode-host are modified builds of OpenAI Codex' \
        '(Apache-2.0, see LICENSE and CODEX-NOTICE). They statically link the components below.' \
        'Every component is available in source form: Rust crates from crates.io or the Git' \
        'revision named in Codex'"'"'s Cargo.lock, and native libraries from the projects named here.' \
        'MPL-2.0 components are unmodified; their source is at the crate repositories listed.'

    rule 'Part 1. Rust crates, grouped by license text'
    jq -rs '
        [.[].licenses[] | {id, name, text, crates: [.used_by[].crate | "\(.name) \(.version)\(if .repository then "  " + .repository else "" end)"]}]
        | group_by(.text)
        | map({id: .[0].id, name: .[0].name, text: .[0].text, crates: ([.[].crates[]] | unique)})
        | sort_by(.id, -(.crates | length))[]
        | "--- \(.name) (\(.id)) ---\nUsed by:\n\(.crates | map("  " + .) | join("\n"))\n\n\(.text)\n"
    ' "$work"/about-*.json

    rule 'Part 2. NOTICE files shipped by Rust crates'
    while read -r name version dir; do
        for file in "$dir"/NOTICE "$dir"/NOTICE.txt "$dir"/NOTICE.md; do
            [[ -f $file ]] || continue
            printf -- '--- %s %s: %s ---\n' "$name" "$version" "${file##*/}"
            cat -- "$file"
            printf '\n'
        done
    done < "$work/crate-dirs"

    rule 'Part 3. Native libraries compiled into the binaries'
    printf '%s\n\n' 'License files of C and C++ sources bundled by -sys crates, V8 and its third-party code, and OpenSSL.'
    while read -r name version dir; do
        [[ $name == *[-_]sys || $name == v8 || $name == openssl-src || $name == ring ||
           $name == tree-sitter || $name == aws-lc-rs ]] || continue
        while IFS= read -r file; do
            printf -- '--- %s %s: %s ---\n' "$name" "$version" "${file#"$dir"/}"
            cat -- "$file"
            printf '\n'
        done < <(license_files "$dir")
    done < "$work/crate-dirs"

    for extra; do
        label=${extra%%=*} file=${extra#*=}
        [[ $label != "$extra" && -f $file ]] || die "Bad extra license argument: $extra"
        printf -- '--- %s ---\n' "$label"
        cat -- "$file"
        printf '\n'
    done

    rule 'OpenAI Codex NOTICE'
    cat -- "$worktree/NOTICE"
} > "$work/notices"

[[ $(wc -l < "$work/crates") -gt 500 ]] || die 'Unexpectedly few crates were found.'
mv -f -- "$work/notices" "$output"
printf 'Wrote %s: %s crates, %s bytes.\n' "$output" "$(wc -l < "$work/crates")" "$(stat -c %s -- "$output")"
