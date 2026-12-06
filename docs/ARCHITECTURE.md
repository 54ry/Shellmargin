# Architecture and update pipeline

Claude-Style-Codex patches the native Rust TUI in OpenAI Codex. The source baseline is release `rust-v0.174.0`, commit `2d42293d1d32079068f1e4ed8aa70fdbf146ec01`. That version matches the installed mise Codex. The pinned Rust toolchain is `1.99.1`. The reference is Claude Code 2.1.337 in Ghostty. [Official Codex release](https://github.com/openai/codex/releases/tag/rust-v0.174.0) · [Upstream build instructions](https://github.com/openai/codex/blob/2d42293d1d32079068f1e4ed8aa70fdbf146ec01/docs/install.md)

## Architecture

Four Git patches in `patches/` enable the compact presentation at build time with `CODEX_TUI_COMPACT=1`. The patched code reads the same state Codex uses for its native display. The composer uses the terminal background and shows the effective reasoning effort on its upper rule when it fits. The transcript retains native Markdown, links, code highlighting, diff rendering, collapsed tool activity, selection, and scrolling.

| Modified source under `codex-rs/tui/src/` | Change |
| --- | --- |
| `style.rs` | Compact build switch and transparent submitted prompts |
| `bottom_pane/chat_composer.rs` | Horizontal rules and live reasoning effort |
| `history_cell/session.rs` | Original pixel mark with actual version, model, effort, and directory |
| `history_cell/messages.rs` | Compact user and assistant messages, including streaming |
| `status_indicator_widget.rs` | Compact activity glyph that respects reduced motion |
| `chatwidget/status_surfaces.rs` | Adds Codex's confirmed permissions field when the user has left the status line at its default |
| `empty_state_animation.rs` | The compact profile leaves the empty transcript blank instead of drawing the large startup animation |
| `bottom_pane/chat_composer/snapshot_tests.rs` and `history_cell/session_transcript_tests.rs` | Composer and startup snapshots, including the full-access warning |

Bottom anchoring uses Codex's native `tui.fullscreen_transcript` and alternate screen. The upstream defaults also collapse completed tool activity and support expansion. Current preferences, including a custom status line or `--no-alt-screen`, take precedence. Agent navigation, warnings, and permission prompts use their native surfaces. [Codex configuration reference](https://developers.openai.com/codex/config-reference)

## Installation and rollback

The command links in `~/.local/bin` are installed on this machine. `codex` and `codex-stock` currently resolve to the mise installation. `codex-stock` follows mise's global Codex installation and uses its `latest` link when the global link is absent. The installer refuses to replace unrelated commands.

When GitHub and the pinned Rust toolchain are reachable, stage the installed version from this directory:

```bash
./install.sh
codex-update --stage
```

The updater prints the build ID and the path to the verified candidate. Run that binary directly for the initial manual verification below. After those checks pass, use the printed ID to select the candidate and enable ordinary interactive Bash invocation. The Bash function gives the launcher precedence over the mise command wrapper on Omarchy.

```bash
codex-update --activate BUILD_ID
./install.sh --bash
```

Open a new interactive Bash shell after running the installer. The launcher uses `exec` and does no network access or compilation at launch. Use `codex-stock` at any time. `codex-update --stock` immediately selects the mise binary for the launcher. `codex-update --rollback` selects the previous verified binary when its release is still current, and otherwise selects mise Codex.

## Updates and provenance

`codex-update --check` queries the latest stable release from GitHub. `codex-update` stages that release in an isolated detached worktree. For unattended promotion, an activated build with the same patch digest must already exist. Changes to the TUI patch series or a new local lockfile override require staging and review before activation.

The updater compares GitHub's exact tag and commit data with the fetched Git object. It verifies immutable release attestations with `gh` and uses GitHub-verified tag or commit signatures for mutable releases. The initial release also has a hard-coded commit pin and can use that pin when a signature or attestation is unavailable. A subsequent release without verified provenance stops the update. [GitHub release attestation verification](https://cli.github.com/manual/gh_release_verify)

Promotion requires exact patch application, an allowlist check, locked stock and compact tests, compact-profile snapshots, locked stock and compact release builds, and CLI smoke checks. Tests run in upstream's CI configuration (workspace version `0.0.0`, unmodified upstream lockfile) in a second worktree; release builds use the tag as published with the reviewed lockfile. A test that fails in the shared libtest process is rerun once alone and must pass there, which matches upstream's nextest configuration (one process per test, one retry); every such retry is logged as `ISOLATED-RETRY-PASS`. More than 40 failures in one suite stop the update. Both builds use the same frozen `Cargo.lock`. Selection rechecks the candidate binary's SHA-256 digest. A patch conflict stops the update. The build ID binds the source commit, patch series, and lockfile digest. An atomic selection file records the active and previous builds. Logs and candidates live under `${XDG_DATA_HOME:-$HOME/.local/share}/codex-tui`. Once a check records a newer upstream release, the launcher selects mise Codex if the custom build is older. Update the official package through mise if its version is also behind. The check does not classify security fixes, so the fallback applies to every newer stable release.

The 0.174.0 release needs a lockfile correction for the workspace's own crate versions. The commit-specific review includes the full diff and both digests. For future releases, `codex-update --review-lockfile` generates a proposal without building. Normal staging stops if an unresolved lockfile needs an unreviewed change. [Cargo.lock review and environment comparison](LOCKFILE-REVIEW.md)

The optional timer only checks for releases. It is shipped disabled. User-level installation:

```bash
install -Dm644 systemd/codex-tui-check.service ~/.config/systemd/user/codex-tui-check.service
install -Dm644 systemd/codex-tui-check.timer ~/.config/systemd/user/codex-tui-check.timer
systemctl --user daemon-reload
systemctl --user enable --now codex-tui-check.timer
```

## Build environment

`cargo_run` starts Cargo with a cleared environment, the pinned Rust toolchain, an 8 MiB test stack, and stdin from `/dev/null`. `CARGO_HOME` and `CARGO_TARGET_DIR` live under `~/.local/share/codex-tui`. Incremental builds are disabled. `CODEX_TUI_BUILD_JOBS` overrides the default parallelism of the CPU count minus two on hosts with more than four CPUs. The fixed source worktree paths under `~/.local/share/codex-tui/stage/` keep Cargo's workspace package IDs stable across runs.

Cargo normally uses a disk-backed `TMPDIR` under `/var/tmp` because the CLI daemon tests copy a large debug binary. The Linux sandbox suite uses a separate directory under `/tmp`, where upstream's workspace sandbox expects its temporary fixtures to be writable.

The `v8` crate otherwise downloads an unpinned static library at build time. As upstream's `setup-rusty-v8` action does, the updater reads the `v8` version from the lockfile, downloads `librusty_v8_ptrcomp_sandbox_release_x86_64-unknown-linux-gnu.a.gz`, its binding and its manifest from the `rusty-v8-v<version>` release of `openai/codex`, and checks all three against the checksum files in the verified source tree (`third_party/v8/`). They are cached in `~/.local/share/codex-tui/v8/<version>/` and re-verified on every run. `RUSTY_V8_ARCHIVE_SHA256` makes the build script verify the archive again. A release without those checksum files stops the update.

### 2026-12-06 staging failure (`[local update log]`)

The run did not hang and was not killed: `cargo test -p codex-tui --lib` aborted with `has overflowed its stack` / `SIGABRT` in `analytics::plan::tests::plan_gate_prevents_requests_and_unavailable_plan_does_not_block_other_reports`, and the updater stopped with exit 101 and `result=failed`. No OOM event, disk or tmpfs pressure was involved (32 GB RAM, 359 GB free). Upstream sets `RUST_MIN_STACK=8388608` for every test run; `env -i` had removed it. Rerunning that test binary reproduced the abort at the default stack and passed with 8 MiB. With the stack fixed, 48 of 6,503 stock tests still failed: 40 were snapshot diffs from the release version `0.174.0` versus upstream's `0.0.0`, six were insta "inline snapshot assertions in loops" errors that occur only when tests share a process, and two were timing-sensitive. The test-tree and isolated-retry changes above address those causes without skipping tests.

The `WARNING: terminal is not fully functional` / `Press RETURN` prompt came from `git diff --cached --check` in the lockfile step writing to the terminal: with `env -i`, `TERM` was unset and Git started `less`. `upstream_git` now passes `--no-pager` and `GIT_PAGER=cat`.

## Security

The TUI patch series is confined to the files listed above. The separate release-specific lockfile review is confined to `codex-rs/Cargo.lock`. Authentication, subscription routing, agents, tools, system prompts, sandboxing, approval rules, MCP, and persistence are provided by the exact upstream release. The updater keeps the mise installation intact. It scopes build logs to provenance, compilation, tests, and command-help probes. The stock and custom launchers pass arguments and standard streams through to the executable.

Verification status is recorded in [VERIFICATION.md](VERIFICATION.md).
