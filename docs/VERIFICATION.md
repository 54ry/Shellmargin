# Verification record

Baseline: OpenAI Codex `rust-v0.174.0` (`2d42293d1d32079068f1e4ed8aa70fdbf146ec01`), Rust 1.99.1, Arch Linux (Omarchy), x86_64, Ghostty. Status as of 2026-12-06. "Passed" means the check ran on this machine and passed; nothing below is inferred.

## Passed

| Area | Check | Evidence |
| --- | --- | --- |
| Provenance | Release tag resolves to the pinned commit; fetched commit matches | updater log `upstream=… provenance=pinned-upstream-commit` |
| Lockfile | Upstream `Cargo.lock` resolves `--locked --offline` in the test configuration; reviewed lockfile resolves `--locked --offline` for release builds | updater logs |
| V8 | Prebuilt `rusty_v8` 152.2.0 archive, binding and manifest match the release tree's `third_party/v8` checksums | `v8=152.2.0 archive_sha256=b3b490f2…` |
| Stock tests | `codex-tui --lib`: 6,492 passed in the shared run and 7 more passed in isolation | `[local update log]` |
| Stock tests | Full `codex-cli` suite passed after 16 isolated retries | `[local update log]` |
| Stock tests | Linux sandbox integration suite with `TMPDIR=/tmp`: 76 passed, 3 upstream tests ignored | Direct rerun of the existing integration test binary after the handoff run |
| Compact tests | `compact_profile_session_header`, `compact_profile_composer_frame` snapshots (layout, narrow widths, transparent cells) | earlier log `[local update log]` |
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
| Release candidate | A complete staging run with the current updater is pending. The handoff run exited before the compact snapshots and release builds. |
| Rendering in Ghostty with transparency | tmux captures prove no background colour is emitted; a visual check in Ghostty with its transparent background is part of the activation review. |
| Skills, hooks, plugins, subagent conversations, image attachments, `/review` | Native code paths are untouched by the patches, but not exercised live with the customized build. |
| Update and rollback against a real newer upstream release | Covered only by launcher fixtures until 0.175.0 or later exists. |
| Systemd check timer | Unit files exist; not enabled or exercised. |

## Handoff staging run

`[local update log]` (pipeline revision `4571b8ef…`) ended at 00:48 EST on 2026-12-06 with exit 1. The stock TUI and CLI suites passed. One `codex-linux-sandbox` integration test failed both in the shared run and in isolation because its fixture under `/var/tmp` became read-only inside the sandbox. The same integration binary passed with fixtures under `/tmp`. The updater now gives the Linux sandbox suite its own `/tmp` directory and keeps the disk-backed `/var/tmp` for the CLI suite.

For subsequent service runs:

```bash
systemctl --user status codex-refined-stage
journalctl --user -u codex-refined-stage.service -f
```

On success the log records `result=passed` and the updater prints the verified build ID and path. Review that binary before activation. [Activation, updates and rollback](../README.md#activation-updates-and-rollback)

## Preview build

`codex-preview` runs a **debug** build of the four-patch series from `~/.local/share/codex-tui/preview/` after checking its SHA-256. It is not release-verified and never replaces `codex` or `codex-stock`.
