# Changelog

## v0.1.0 candidate

- Install alongside official Codex with a separate `codex-tui` command and clean uninstall.
- Use a reviewed source pin, build the two matching helpers, and verify the complete bundle before launch.
- Check upstream independently of selection. Roll back offline to the previous verified build or stock Codex.
- Run lightweight scheduled compatibility checks and a separate full source release verification workflow.

## Before v0.1.0 (2026-12-06)

### Changed
- Renamed the project and GitHub repository to Claude-Style-Codex.

### Added
- Patch 0004: three-row header with original Codex mark, `with <effort> effort` and the account's plan; `❯` prompt for the composer and submitted messages; effort fill glyph with `/model` hint on the composer rule; no onboarding list or empty-state animation in the compact profile.
- `codex-preview` launcher for an unverified preview build, checksum-checked.
- `checks/visual.sh` tmux capture harness; `checks/updater.sh` regression checks.
- Pinned prebuilt V8 from upstream release assets, verified against the release tree's checksums.
- Project documentation, license, notice and CI checks.

### Fixed
- Staging aborted in `codex-tui` tests with a stack overflow: tests now get upstream's 8 MiB `RUST_MIN_STACK`.
- `WARNING: terminal is not fully functional` pager prompt during staging: Git runs with `--no-pager`.
- Version-dependent snapshot failures: tests run in upstream CI's configuration (workspace version 0.0.0, upstream lockfile).
- insta shared-process and timing failures: failed tests are rerun once in isolation, as upstream's nextest does.
- `Disk quota exceeded` in daemon packaging tests: tests use a disk-backed `TMPDIR`; `--no-fail-fast` runs every test binary.
- The Linux sandbox suite uses a dedicated directory under `/tmp` so its fixtures run inside the writable root expected by upstream.
- Staging moved from tmpfs `/tmp` to a persistent fixed path.
- Build IDs include the verification pipeline's digest.

## 2026-12-05

- Initial patch series 0001–0003, launchers (`codex`, `codex-stock`, `codex-update`), reviewed Cargo.lock correction for 0.174.0, launcher and lockfile checks.
