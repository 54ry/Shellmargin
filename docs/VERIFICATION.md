# Verification record

## Existing Codex 0.174.0 build

The original build passed on Arch Linux x86-64 with upstream Rust 1.99.1 at commit `2d42293d1d32079068f1e4ed8aa70fdbf146ec01`. It remains the local recovery build.

- Upstream TUI, CLI and Linux sandbox suites passed in the staging run, including isolated retries. That run compared stock and compact version output and help for `exec`, `resume`, `mcp` and `plugin`.
- The two compact snapshots passed. The stock and compact binaries were built from the same source. Both runtime helpers were present and hashed in the corrected bundle.
- In a disposable authenticated session the compact build used the existing keyring, edited a file, ran a check and resumed the saved conversation. It displayed the native write approval prompt, and denial left no file. The README screenshots are from the 0.174.0 sessions.

## v0.1.0 candidate checks

- The reviewed lockfile and all five patches apply at the pinned commit. Only the nine allowlisted Rust files change. Each carries a modification notice.
- Isolated shell tests passed for installation, conflicts, concurrent install and update, failed update checks, corrupt bundles and selection, command forwarding, rollback and uninstall. A separate installer smoke used the existing real compact bundle in a disposable home. The Arch-packaged stock CLI reported the matching version.
- Stock and compact builds rendered in a clean, offline PTY at 60×20, 100×30 and 160×45. A pasted Unicode multiline draft repainted after resizing from 160×45 to 60×20. Cached compact tests covered attachments, Unicode paste, warning visibility, paged transcripts, resize and reflow, approval overlays and confirmed permission mode.
- A separate group of 46 inherited sandbox tests passed with a private `/tmp`. The new tmux capture harness could not run in this execution environment because its private socket bind was denied. The PTY check ran separately.
- The revised source pipeline resolved the reviewed lockfile and validated the V8 inputs with an isolated home and copied dependency cache. The release compile stopped when DNS prevented Cargo from fetching a missing registry dependency. A fresh build of the CLI and both helpers and a hosted full-verification run are pending.
- Upstream 0.173.0 rejects the first composer patch. A real install and upgrade across two compatible upstream versions remains unverified.

The current patch scope preserves the upstream implementations of MCP, skills, plugins, hooks, subagents, auth and session storage. Fresh live tests of each feature, extended interactive transcript scrolling and additional platforms remain unverified.

## Privacy review

Reviewed nine original commits, 75 unique blobs, four screenshots and 14 available Actions job logs across seven runs. The logs and screenshots had no identified sensitive matches. Those runs listed no artifacts. No credentials were found in the reviewed scope. The original history contains four text captures with subscription details and six commit identities with a personal email. The current tree removes all eight text captures. Historical copies and author metadata still need an owner decision before public visibility. GitHub exposed only the private repository's main branch at review time. The connector could not enumerate remote tags or earlier job attempts.
