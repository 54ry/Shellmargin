#!/bin/bash
# Packages a bundle built by release/build-static.sh with its license files.
#
# Usage: release/package.sh BUILD_DIR NOTICES_FILE TAG REPOSITORY
#
# Writes BUILD_DIR/dist/: shellmargin-TAG-linux-x86_64.tar.xz, SHA256SUMS,
# THIRD_PARTY_NOTICES.txt and prebuilt, the manifest to commit as bin/prebuilt.
set -euo pipefail
umask 022
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
bin_dir="$project/bin"
source "$bin_dir/common"

build=$(realpath -e -- "${1:?Supply the build directory.}")
notices=$(realpath -e -- "${2:?Supply THIRD_PARTY_NOTICES.txt.}")
tag=${3:?Supply the release tag.}
repository=${4:?Supply OWNER/REPOSITORY.}
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] || die 'Use a tag like v0.2.0.'
[[ $repository =~ ^[A-Za-z0-9-]+/[A-Za-z0-9._-]+$ ]] || die 'Use OWNER/REPOSITORY.'
id=$(< "$build/build-id")
lockfile=$(< "$build/lockfile-sha256")
[[ $id =~ $release_id_pattern && $lockfile =~ ^[a-f0-9]{64}$ ]] || die 'Missing build ID or lockfile digest.'
candidate_verified "$build/bundle" || die 'The bundle failed its integrity check.'

name="shellmargin-$tag-linux-x86_64"
dist="$build/dist"
root="$build/package/$name"
mkdir -p -- "$dist" "$root"
cp -- "$build"/bundle/{codex,codex-exec-server,codex-code-mode-host,verified} "$root/"
cp -- "$project/LICENSE" "$project/NOTICE" "$root/"
cp -- "$notices" "$root/THIRD_PARTY_NOTICES.txt"
cat > "$root/README.txt" <<EOF
Shellmargin $tag prebuilt bundle for Linux x86-64 (static, musl).

Install it from a checkout of https://github.com/$repository at $tag:
    ./install.sh && shellmargin-update
or, with this archive already downloaded:
    shellmargin-update --bundle $name.tar.xz

The executables are modified builds of OpenAI Codex. See LICENSE, NOTICE and
THIRD_PARTY_NOTICES.txt. Source: the tagged checkout, which pins the upstream commit,
the reviewed Cargo.lock and the patch series these executables were built from.
EOF
# Stable metadata keeps the archive independent of the build host's clock and users.
epoch=${SOURCE_DATE_EPOCH:-$(git -C "$project" log -1 --format=%ct)}
tar -C "$build/package" --sort=name --mtime="@$epoch" --owner=0 --group=0 --numeric-owner \
    --format=gnu -cf - "$name" | xz -6 -T0 > "$dist/$name.tar.xz"
cp -- "$notices" "$dist/THIRD_PARTY_NOTICES.txt"
(cd "$dist" && sha256sum -- "$name.tar.xz" THIRD_PARTY_NOTICES.txt > SHA256SUMS)
{
    printf '# Prebuilt bundle for this checkout, from the binary workflow. See docs/RELEASE.md.\n'
    printf 'id=%s\nlockfile_sha256=%s\n' "$id" "$lockfile"
    printf 'url=https://github.com/%s/releases/download/%s/%s.tar.xz\n' "$repository" "$tag" "$name"
    printf 'sha256=%s\n' "$(file_digest "$dist/$name.tar.xz")"
} > "$dist/prebuilt"
printf 'Packaged %s (%s bytes)\n' "$dist/$name.tar.xz" "$(stat -c %s -- "$dist/$name.tar.xz")"
