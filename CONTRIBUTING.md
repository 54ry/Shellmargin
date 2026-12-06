# Contributing

Claude-Style-Codex maintains a small presentation-only patch series for OpenAI Codex.

## Rules

1. Presentation only. Changes go in `codex-rs/tui/src/` and must be gated on `crate::style::COMPACT_LAYOUT`, so the stock build is unchanged.
2. Every displayed value must come from real Codex runtime state.
3. Add or update a `compact_profile_*` test for every visual change. The updater requires the snapshots listed in `compact_snapshots` in `bin/codex-update` to pass.
4. A new file in the series must be added to `patches/paths` **and** the `check_scope` allowlist; `checks/updater.sh` verifies they agree.
5. No credentials, session data, logs, binaries or machine-specific paths in commits.

## Workflow

```bash
# a scratch worktree of the pinned release with the series applied
git -C ~/.local/share/codex-tui/upstream.git worktree add --detach /path/to/work <commit>
cd /path/to/work
git apply --index /path/to/Claude-Style-Codex/lockfiles/<commit>.patch && git commit -qm lockfile
git am /path/to/Claude-Style-Codex/patches/*.patch
# edit, then
CODEX_TUI_COMPACT=1 RUST_MIN_STACK=8388608 cargo test --locked -p codex-tui --lib compact_profile
git format-patch --zero-commit -o /path/to/Claude-Style-Codex/patches <base>..HEAD
```

Before opening a pull request run:

```bash
bash checks/updater.sh && bash checks/launchers.sh && bash checks/lockfile.sh
codex-update --stage
```

and attach `checks/visual.sh` captures (sanitize paths and account details).
