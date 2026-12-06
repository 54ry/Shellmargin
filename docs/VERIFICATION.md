# Verification record

## Existing Codex 0.174.0 build

The original build passed on Arch Linux x86-64 with upstream Rust 1.99.1 at commit `2d42293d1d32079068f1e4ed8aa70fdbf146ec01`. It remains the local recovery build.

- Upstream TUI, CLI and Linux sandbox suites passed in the staging run, including isolated retries. That run compared stock and compact version output and help for `exec`, `resume`, `mcp` and `plugin`.
- The two compact snapshots passed. The stock and compact binaries were built from the same source. Both runtime helpers were present and hashed in the corrected bundle.
- In a disposable authenticated session the compact build used the existing keyring, edited a file, ran a check and resumed the saved conversation. It displayed the native write approval prompt, and denial left no file. The README screenshots are from the 0.174.0 sessions.

## v0.1.0 candidate checks

- Hosted shell lint, shell regressions and pinned patch checks passed on the private release-prep branch. The reviewed lockfile and all five patches apply at the pinned commit. Only the nine allowlisted Rust files change. Each carries a modification notice.
- Isolated shell tests passed for installation, conflicts, concurrent install and update, failed update checks, corrupt bundles and selection, command forwarding, rollback and uninstall. An installer smoke from the source archive used the existing real compact bundle and the Arch-packaged stock CLI in a disposable home. It passed launch, rollback and uninstall while preserving native configuration and the stock command.
- Stock and compact builds rendered in a clean, offline PTY at 60×20, 100×30 and 160×45. A pasted Unicode multiline draft repainted after resizing from 160×45 to 60×20. Cached compact tests covered attachments, Unicode paste, warning visibility, paged transcripts, resize and reflow, approval overlays and confirmed permission mode.
- A separate group of 46 inherited sandbox tests passed with a private `/tmp`. The new tmux capture harness could not run in this execution environment because its private socket bind was denied. The PTY check ran separately.
- The Shellmargin release branch passed the shell regressions, patch application, lockfile replay and modification-notice checks. The isolated build resolved the reviewed lockfile and verified the V8 inputs. Cargo could not reach crates.io for missing dependencies in the clean release build. A fresh build of the CLI and both helpers and full release verification are pending.
- Upstream 0.173.0 rejects the first composer patch. v0.1.0 targets only 0.174.0. Cross-version upgrades are future work.

The current patch scope preserves the upstream implementations of MCP, skills, plugins, hooks, subagents, auth and session storage. Fresh live tests of each feature, extended interactive transcript scrolling and additional platforms remain unverified.
