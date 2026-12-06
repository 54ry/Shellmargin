#!/bin/bash
set -euo pipefail
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
fixture=$(mktemp -d /tmp/codex-tui-launchers.XXXXXXXX)
trap 'rm -rf -- "$fixture"' EXIT
export CODEX_TUI_DATA_DIR="$fixture/data"
state="$CODEX_TUI_DATA_DIR"
patch_hash=$(printf '%064d' 1)
commit=$(printf '%040d' 1)
id="0.174.0_${commit}_${patch_hash}"
candidate="$state/releases/$id"

"$project/bin/codex-stock" exec --help > "$fixture/stock"
"$project/bin/codex" exec --help > "$fixture/launcher"
cmp "$fixture/stock" "$fixture/launcher"

mkdir -p -- "$candidate" "$fixture/path"
cat > "$candidate/codex" <<'STUB'
#!/bin/bash
read -r from_stdin
printf '%s\n' "$PWD" "$LAUNCH_FIXTURE_ENV" "$from_stdin" "$#"
printf '<%s>\n' "$@"
exit 23
STUB
chmod +x "$candidate/codex"
digest=$(sha256sum -- "$candidate/codex" | cut -d ' ' -f 1)
printf 'result=passed\nbinary_sha256=%s\n' "$digest" > "$candidate/verified"
for helper in codex-exec-server codex-code-mode-host; do
    cp -- "$candidate/codex" "$candidate/$helper"
    printf 'helper_sha256_%s=%s\n' "$helper" "$digest" >> "$candidate/verified"
done
printf '%s stock\n' "$id" > "$state/selection"
printf '0.174.0\n' > "$state/latest-stable"

export LAUNCH_FIXTURE_ENV='caller environment'
cd "$fixture"
result=0
printf 'caller input\n' | "$project/bin/codex" 'arg with spaces' '--literal' '' > "$fixture/launcher" || result=$?
[[ $result == 23 ]]
printf '%s\n' "$fixture" "$LAUNCH_FIXTURE_ENV" 'caller input' 3 '<arg with spaces>' '<--literal>' '<>' \
    > "$fixture/expected"
cmp "$fixture/expected" "$fixture/launcher"

cat > "$fixture/path/curl" <<'STUB'
#!/bin/bash
printf '%s\n' '{"draft":false,"prerelease":false,"tag_name":"rust-v0.175.0"}'
STUB
chmod +x "$fixture/path/curl"
cat > "$fixture/path/current-release" <<'STUB'
#!/bin/bash
printf '%s\n' '{"draft":false,"prerelease":false,"tag_name":"rust-v0.174.0"}'
STUB
chmod +x "$fixture/path/current-release"
# Preserve the planted candidate's verification record and exercise checksum rejection.
cp -- "$fixture/path/curl" "$fixture/next-release"
cp -- "$fixture/path/current-release" "$fixture/path/curl"
mv -- "$candidate/codex-exec-server" "$fixture/exec-server"
"$project/bin/codex" exec --help > "$fixture/launcher"
cmp "$fixture/stock" "$fixture/launcher"
cp -- "$fixture/exec-server" "$candidate/codex-exec-server"
printf '\n# Changed helper.\n' >> "$candidate/codex-exec-server"
if PATH="$fixture/path:$PATH" "$project/bin/codex-update" --activate "$id" 2>"$fixture/activation-error"; then
    printf 'A changed runtime helper was accepted.\n' >&2
    exit 1
fi
rg -Fxq 'The runtime helper codex-exec-server no longer matches the verified build.' "$fixture/activation-error"
mv -f -- "$fixture/exec-server" "$candidate/codex-exec-server"
printf '\n# Content changed after verification.\n' >> "$candidate/codex"
if PATH="$fixture/path:$PATH" "$project/bin/codex-update" --activate "$id" 2>"$fixture/activation-error"; then
    printf '%s\n' 'A changed candidate was accepted.' >&2
    exit 1
fi
rg -Fxq 'The candidate binary no longer matches the verified build.' "$fixture/activation-error"
cp -- "$fixture/next-release" "$fixture/path/curl"
# The fixture never sends requests to GitHub or interacts with a desktop notification daemon.
ln -s -- /usr/bin/true "$fixture/path/notify-send"
PATH="$fixture/path:$PATH" "$project/bin/codex-update" --check
[[ $(< "$state/latest-stable") == 0.175.0 ]]
"$project/bin/codex" exec --help > "$fixture/launcher"
cmp "$fixture/stock" "$fixture/launcher"
if PATH="$fixture/path:$PATH" "$project/bin/codex-update" --activate "$id"; then
    printf '%s\n' 'An obsolete build was accepted.' >&2
    exit 1
fi
"$project/bin/codex-update" --rollback
[[ $(< "$state/selection") == "stock $id" ]]
printf '%s\n' 'PASS launcher parity, argument and environment forwarding, release check, checksum rejection, stale-build fallback and rollback'
