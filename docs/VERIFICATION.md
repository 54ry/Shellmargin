# Verification record

Baseline: OpenAI Codex `rust-v0.174.0` (`2d42293d1d32079068f1e4ed8aa70fdbf146ec01`), Rust 1.99.1, Arch Linux (Omarchy), x86_64, Ghostty. Status as of 2026-12-06. "Passed" means the check ran on this machine and passed; nothing below is inferred.

## Passed

| Area | Check | Evidence |
| --- | --- | --- |
| Provenance | Release tag resolves to the pinned commit; fetched commit matches | updater log `upstream=… provenance=pinned-upstream-commit` |
| Lockfile | Upstream `Cargo.lock` resolves `--locked --offline` in the test configuration; reviewed lockfile resolves `--locked --offline` for release builds | updater logs |
| V8 | Prebuilt `rusty_v8` 152.2.0 archive, binding and manifest match the release tree's `third_party/v8` checksums | `v8=152.2.0 archive_sha256=b3b490f2…` |
| Stock tests | `codex-tui --lib`: 6,492 passed in the shared run; the other 7 (6 insta shared-process errors, 1 timing) passed alone | log `[local update log]`, `ISOLATED-RETRY-PASS` lines |
| Stock tests | `codex-linux-sandbox`: all passed, no retries | same log |
| Compact tests | `compact_profile_session_header`, `compact_profile_composer_frame` snapshots (layout, narrow widths, transparent cells) | same log |
| Patch scope | Four patches apply exactly; only the nine allowlisted TUI files change; no mode changes or added files; whitespace check | `scope=passed` |
| Launchers | Argument, stdin, environment and exit-status forwarding; checksum rejection; stale-build fallback; rollback to stock | `checks/launchers.sh` |
| Lockfile tooling | Stale-lock rejection, review generation, replay, digest and scope checks | `checks/lockfile.sh` |
| Updater fixes | No pager, 8 MiB test stack, persistent stage, detached stdin, pinned V8, retry parser, scope list agreement | `checks/updater.sh` |
| Live preview build (debug, four patches) | Startup at 60×20, 100×30, 160×45; live resize 100×30→72×24; bottom-anchored composer; no background colours in any capture | `checks/visual.sh`, `assets/` |
| Live preview build | Conversation with streaming reply and `Working` indicator; collapsed tool activity; F4 expansion of tool activity | `assets/after-conversation-tools.txt`, `after-activity-expanded.txt` |
| Live preview build | Read-only sandbox write produced the native approval prompt; denial was enforced (no file written) | `assets/after-approval-*.txt` |
| Live preview build | Effort indicator follows runtime state (`alt+.` → `● xhigh`, `alt+,` → `◕ high`); footer shows actual permission mode | `assets/after-effort-raised.txt` |
| Live preview build | `resume --last` restores the conversation; `login status` reports ChatGPT login; `mcp list` identical to stock; `exec` returns the model reply with exit 0 | session notes 2026-12-06 |
| Stock install | mise Codex 0.174.0 still resolves as `codex` and runs | `type -a codex`, `codex --version` |

## Not yet passed (pending)

| Item | Status |
| --- | --- |
| `codex-cli` full test suite | The 2026-12-06 run stopped at the first failing test binary (`app_server_daemon`: tmpfs quota while copying the 1.4 GB debug binary into `/tmp`). Those 15 tests passed alone, but later `codex-cli` test binaries did not run. Fixed in the updater (`TMPDIR` on disk, `--no-fail-fast`); needs a fresh staging run. |
| Release candidate | No release-verified compact binary has been selected. The candidate from the run above must not be activated: the pipeline that produced it is superseded, and the build ID now includes the pipeline digest so it is not reused. |
| Rendering in Ghostty with transparency | tmux captures prove no background colour is emitted; a visual check in Ghostty with its transparent background is part of the activation review. |
| Skills, hooks, plugins, subagent conversations, image attachments, `/review` | Native code paths are untouched by the patches, but not exercised live with the customized build. |
| Update and rollback against a real newer upstream release | Covered only by launcher fixtures until 0.175.0 or later exists. |
| Systemd check timer | Unit files exist; not enabled or exercised. |

## Staging run in progress

Run `[local update log]` (pipeline revision `4571b8ef…`, test `TMPDIR` under `/var/tmp`) runs as the user unit `codex-refined-stage.service`. At handoff (2026-12-06): `codex-tui` stock suite passed (6,492 in the shared run, 7 passed in isolated retries); the full `codex-cli` suite was running; `codex-linux-sandbox`, compact snapshot tests and both release builds had not run yet. The previous run (`[local update log]`) failed correctly because a test `TMPDIR` under `$HOME` broke a path substitution; fixed in `eea1fb0`. Follow it with:

```bash
systemctl --user status codex-refined-stage
tail -f "$(ls -t ~/.local/share/codex-tui/logs/update-*.log | head -n 1)" | grep -E '^(Running|PASS|ISOLATED|result|Update failed)'
```

On success the log ends with `result=passed` and the updater prints `Verified build <ID>`. Review that binary (see README "Activation") before `codex-update --activate <ID>`. On failure, nothing is selected and `codex` keeps using the official binary.

## Preview build

`codex-preview` runs a **debug** build of the four-patch series from `~/.local/share/codex-tui/preview/` after checking its SHA-256. It is not release-verified and never replaces `codex` or `codex-stock`.
