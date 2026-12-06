#!/bin/bash
set -euo pipefail
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
export HOME="$fixture/home" XDG_DATA_HOME="$fixture/share" MISE_DATA_DIR="$fixture/mise"
export CODEX_TUI_DATA_DIR="$fixture/share/codex-tui"
unset CODEX_TUI_STOCK CODEX_TUI_STOCK_RUNNING
state=$CODEX_TUI_DATA_DIR
mkdir -p -- "$HOME" "$fixture/official" "$fixture/net"
cat > "$fixture/official/codex" <<'STUB'
#!/bin/bash
printf 'stock'
printf ' <%s>' "$@"
printf '\n'
STUB
chmod +x "$fixture/official/codex"
export PATH="$HOME/.local/bin:$fixture/official:$PATH"
"$project/install.sh"
[[ $(codex-tui 'arg with spaces' '') == 'stock <arg with spaces> <>' ]]
[[ $(codex-stock test) == 'stock <test>' ]]

commit=$(printf '%040d' 1)
patch_hash=$(printf '%064d' 1)
old="0.174.0_${commit}_${patch_hash}"
new="0.175.0_${commit}_${patch_hash}"
candidate="$state/releases/$old"
mkdir -p -- "$candidate"
cat > "$candidate/codex" <<'STUB'
#!/bin/bash
read -r input
printf '%s\n' "$PWD" "$LAUNCH_FIXTURE_ENV" "$input" "$#"
printf '<%s>\n' "$@"
exit 23
STUB
chmod +x "$candidate/codex"
digest=$(sha256sum < "$candidate/codex")
digest=${digest%% *}
printf 'result=passed\nbinary_sha256=%s\n' "$digest" > "$candidate/verified"
for helper in codex-exec-server codex-code-mode-host; do
    cp -- "$candidate/codex" "$candidate/$helper"
    printf 'helper_sha256_%s=%s\n' "$helper" "$digest" >> "$candidate/verified"
done
cp -R -- "$candidate" "$state/releases/$new"
codex-update --activate "$old"

export LAUNCH_FIXTURE_ENV='caller environment'
cd "$fixture"
result=0
printf 'input\n' | codex-tui 'arg with spaces' '--literal' '' > "$fixture/result" || result=$?
[[ $result == 23 ]]
printf '%s\n' "$fixture" "$LAUNCH_FIXTURE_ENV" input 3 '<arg with spaces>' '<--literal>' '<>' > "$fixture/expected"
cmp "$fixture/expected" "$fixture/result"

# Release discovery is network-only and never disables an offline build.
cat > "$fixture/net/curl" <<'STUB'
#!/bin/bash
[[ ${FAIL_NETWORK:-0} == 0 ]] || exit 7
printf '%s\n' '{"draft":false,"prerelease":false,"tag_name":"rust-v0.176.0"}'
STUB
chmod +x "$fixture/net/curl"
PATH="$fixture/net:$PATH" codex-update --check
[[ $(< "$state/latest-stable") == 0.176.0 ]]
if FAIL_NETWORK=1 PATH="$fixture/net:$PATH" codex-update --check; then
    exit 1
fi
codex-update --activate "$new"
[[ $(< "$state/selection") == "$new $old" ]]
codex-update --rollback
[[ $(< "$state/selection") == "$old $new" ]]

fallback() {
    [[ $(codex-tui recover 2>"$fixture/warning") == 'stock <recover>' ]]
    [[ -s $fixture/warning ]]
}
mv -- "$candidate/codex-exec-server" "$fixture/helper"
fallback
ln -s -- "$fixture/helper" "$candidate/codex-exec-server"
fallback
rm -- "$candidate/codex-exec-server"
cp -- "$fixture/helper" "$candidate/codex-exec-server"
printf '\n# changed\n' >> "$candidate/codex-exec-server"
fallback
mv -f -- "$fixture/helper" "$candidate/codex-exec-server"
printf 'result=passed\n' >> "$candidate/verified"
fallback
cp -- "$state/releases/$new/verified" "$candidate/verified"
printf '\n# changed\n' >> "$candidate/codex"
fallback
if codex-update --activate "$old"; then
    exit 1
fi
[[ $(< "$state/selection") == "$old $new" ]]
printf 'stock stock trailing\n' > "$state/selection"
fallback
codex-update --stock
[[ $(< "$state/selection") == 'stock stock' ]]
result=0
CODEX_TUI_STOCK="$fixture/missing-codex" codex-stock 2>"$fixture/missing" || result=$?
[[ $result == 127 ]]
printf '%s\n' 'PASS stock fallback, argument and exit status forwarding, offline activation, newer upstream, rollback, corrupted artifacts and selection.'
