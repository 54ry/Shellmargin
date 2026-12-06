#!/bin/bash
set -euo pipefail
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
mkdir -p -- "$fixture/home" "$fixture/share" "$fixture/bin"
export HOME="$fixture/home" XDG_DATA_HOME="$fixture/share" CODEX_TUI_DATA_DIR="$fixture/share/codex-tui"

exec 7<"$fixture/share"
flock -n 7
for command in "$project/install.sh" "$project/bin/codex-update"; do
    if "$command" >"$fixture/result" 2>&1; then
        exit 1
    fi
    grep -q 'already in progress' "$fixture/result"
done
flock -u 7

# A fresh check handles a failed network request without selecting a build.
cat > "$fixture/bin/curl" <<'STUB'
#!/bin/bash
exit 7
STUB
chmod +x "$fixture/bin/curl"
if PATH="$fixture/bin:$PATH" "$project/bin/codex-update" --check >"$fixture/result" 2>&1; then
    exit 1
fi
grep -q 'Could not check the official GitHub release' "$fixture/result"
[[ ! -e $CODEX_TUI_DATA_DIR/selection ]]
printf '%s\n' 'PASS shared install/update lock and failed first release check.'
