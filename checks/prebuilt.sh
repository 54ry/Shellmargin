#!/bin/bash
# The prebuilt path: pinned digest, download, local bundle, stale manifests and unsafe archives.
set -euo pipefail
source_project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
project="$fixture/project"
mkdir -p -- "$project" "$fixture/home" "$fixture/share" "$fixture/stub" "$fixture/out"
cp -R -- "$source_project"/{bin,patches,lockfiles} "$project/"
rm -f -- "$project/bin/prebuilt"
export HOME="$fixture/home" XDG_DATA_HOME="$fixture/share" SHELLMARGIN_DATA_DIR="$fixture/share/shellmargin"
export SHELLMARGIN_INTEGRATIONS=0 SHELLMARGIN_STOCK="$fixture/stub/official-codex"
printf '%s\n' '#!/bin/bash' 'echo official' > "$SHELLMARGIN_STOCK"
chmod +x -- "$SHELLMARGIN_STOCK"
bin_dir="$project/bin"
source "$bin_dir/common"
source "$bin_dir/upstream"
update="$project/bin/shellmargin-update"
mapfile -t hashes < "$project/lockfiles/$upstream_commit.sha256"
lockfile=${hashes[1]}
id=$(build_id_for "$upstream_version" "$upstream_commit" "$lockfile")

# A bundle of stand-in executables, packaged like release/package.sh does.
make_bundle() {
    local root="$fixture/build/shellmargin-test" archive=$1 name
    rm -rf -- "$fixture/build"
    mkdir -p -- "$root"
    printf '%s\n' '#!/bin/bash' "echo 'codex-cli $upstream_version'" > "$root/codex"
    printf '%s\n' '#!/bin/bash' "echo 'codex-exec-server $upstream_version'" > "$root/codex-exec-server"
    printf '%s\n' '#!/bin/bash' 'echo usage' > "$root/codex-code-mode-host"
    printf '%s\n' notices > "$root/THIRD_PARTY_NOTICES.txt"
    chmod 0755 -- "$root"/codex*
    {
        printf 'result=passed\nbinary_sha256=%s\n' "$(file_digest "$root/codex")"
        for name in "${runtime_helpers[@]}"; do
            printf 'helper_sha256_%s=%s\n' "$name" "$(file_digest "$root/$name")"
        done
        printf 'origin=prebuilt\n'
    } > "$root/verified"
    shift
    "$@"
    tar -C "$fixture/build" -cJf "$archive" shellmargin-test
}
pin() {
    printf 'id=%s\nlockfile_sha256=%s\nurl=https://github.com/example/Shellmargin/releases/download/v0/b.tar.xz\nsha256=%s\n' \
        "$1" "$lockfile" "$(file_digest "$2")" > "$project/bin/prebuilt"
}
fails_with() {
    local message=$1
    shift
    if "$@" > "$fixture/result" 2>&1; then
        cat "$fixture/result" >&2
        exit 1
    fi
    grep -q -- "$message" "$fixture/result" || { cat "$fixture/result" >&2; exit 1; }
}

make_bundle "$fixture/out/good.tar.xz" true
pin "$id" "$fixture/out/good.tar.xz"

# A local bundle file installs and is selected; the launcher runs it.
"$update" --bundle "$fixture/out/good.tar.xz" > "$fixture/result"
[[ $(< "$SHELLMARGIN_DATA_DIR/selection") == "$id stock" ]]
[[ $("$project/bin/shellmargin" --version) == "codex-cli $upstream_version" ]]
[[ -f $SHELLMARGIN_DATA_DIR/releases/$id/THIRD_PARTY_NOTICES.txt ]]
[[ -z $(find "$SHELLMARGIN_DATA_DIR/releases/$id" -perm /077 -print) ]]
"$update" --stock > /dev/null

# The default update downloads the pinned URL. A verified bundle is reused without a download.
cat > "$fixture/stub/curl" <<STUB
#!/bin/bash
while (( \$# )); do
    if [[ \$1 == -o ]]; then cp -- "$fixture/out/good.tar.xz" "\$2"; fi
    if [[ \$1 == -- ]]; then [[ \$2 == https://github.com/example/* ]] || exit 22; fi
    shift
done
STUB
chmod +x -- "$fixture/stub/curl"
rm -rf -- "$SHELLMARGIN_DATA_DIR/releases/$id"
PATH="$fixture/stub:$PATH" "$update" > "$fixture/result"
grep -q 'Downloading https://github.com/example' "$fixture/result"
[[ $(< "$SHELLMARGIN_DATA_DIR/selection") == "$id stock" ]]
[[ -z $(find "$SHELLMARGIN_DATA_DIR/downloads" -type f -print) ]]
printf '%s\n' '#!/bin/bash' 'exit 7' > "$fixture/stub/curl"
"$update" --stock > /dev/null
PATH="$fixture/stub:$PATH" "$update" > /dev/null
[[ $(< "$SHELLMARGIN_DATA_DIR/selection") == "$id stock" ]]
"$update" --stock > /dev/null

# A failed download stops without changing the selection.
rm -rf -- "$SHELLMARGIN_DATA_DIR/releases/$id"
PATH="$fixture/stub:$PATH" fails_with 'Could not download the prebuilt bundle' "$update"
[[ $(< "$SHELLMARGIN_DATA_DIR/selection") == "stock $id" ]]

# Bytes that differ from the pinned digest are refused.
make_bundle "$fixture/out/other.tar.xz" sh -c "echo changed >> '$fixture/build/shellmargin-test/THIRD_PARTY_NOTICES.txt'"
fails_with 'does not match the SHA-256 pinned' "$update" --bundle "$fixture/out/other.tar.xz"

# A bundle whose verification record does not match its executables is refused.
make_bundle "$fixture/out/corrupt.tar.xz" sh -c "echo '# changed' >> '$fixture/build/shellmargin-test/codex'"
pin "$id" "$fixture/out/corrupt.tar.xz"
fails_with 'failed its integrity check' "$update" --bundle "$fixture/out/corrupt.tar.xz"

# Links and other non-regular entries are refused before extraction.
make_bundle "$fixture/out/link.tar.xz" ln -s /etc/passwd "$fixture/build/shellmargin-test/LICENSE"
pin "$id" "$fixture/out/link.tar.xz"
fails_with 'unexpected file types' "$update" --bundle "$fixture/out/link.tar.xz"

# A manifest built from other inputs is not installed.
pin "${upstream_version}_${upstream_commit}_$(printf '%064d' 0)" "$fixture/out/good.tar.xz"
fails_with 'other patches or scripts' "$update" --bundle "$fixture/out/good.tar.xz"
printf 'id=%s\nurl=http://example.com/b.tar.xz\n' "$id" > "$project/bin/prebuilt"
fails_with 'Invalid prebuilt manifest' "$update" --bundle "$fixture/out/good.tar.xz"
[[ $(< "$SHELLMARGIN_DATA_DIR/selection") == "stock $id" ]]
printf '%s\n' 'PASS bundle install, pinned download, reuse, failed download, digest, integrity, unsafe entries and stale manifests.'
