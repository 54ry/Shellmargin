# Verification record

Verified on 2026-12-06 using Arch Linux x86-64, Ghostty, mise Codex 0.174.0 and the upstream Rust 1.99.1 toolchain. Upstream tag `rust-v0.174.0` resolves to `2d42293d1d32079068f1e4ed8aa70fdbf146ec01`.

## Release staging

`[local update log]` ended with exit 1 after the stock TUI and CLI passed. The Linux sandbox suite expected its fixtures to sit under `/tmp`. The CLI suite still needs a disk-backed temp directory for large binaries.

The corrected run, `[local update log]`, finished with `result=passed`.

- The stock TUI had 6,492 passing tests and seven passing isolated retries. The full stock CLI passed after 17 isolated retries. The sandbox suite had 183 unit and 76 integration tests pass with three upstream tests ignored.
- The two compact snapshots passed, including narrow composer layout and transparent cells.
- Both locked release builds passed. Version and help for `exec`, `resume`, `mcp` and `plugin` matched. The patch scope check confirmed nine TUI files with no added files or mode changes.

## Runtime smoke test

The first smoke test found missing helper executables in the staged directory. The bundle now includes byte-for-byte copies of `codex-exec-server` and `codex-code-mode-host` from the matching mise 0.174.0 release. The original CLI binary was reused. The local verification record contains all three SHA-256 digests.

The corrected bundle signed in through the existing keyring. In a disposable repository it edited a Python file, ran a check, resumed the saved conversation and displayed Codex's own approval prompt. Denying the write left no file. The launcher selected the actual candidate and rolled back to mise in disposable launcher state. Shell checks also covered rejection of changed binaries and helpers, incomplete bundles and the stale-release fallback.

The [README screenshots](../assets/screenshots/) show 0.174.0 in Ghostty with the same window size and font. They show the native UI and live demo sessions. Subscription details were masked in the captured pixels.

Build ID:

```text
0.174.0_2d42293d1d32079068f1e4ed8aa70fdbf146ec01_806f3c9ce907b2093567dc7eabb5991b9ffb077cc35b2b24b6c789f9938ecdae
```

## Pending

Permanent Bash activation is awaiting approval. Clean-machine installation and uninstall, a real upgrade across upstream versions, and wider platform coverage remain untested. The debug preview remains available for development.
