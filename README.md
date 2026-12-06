# Codex compact terminal UI

This project patches the native Rust TUI in OpenAI Codex. The source baseline is release `rust-v0.174.0`, commit `2d42293d1d32079068f1e4ed8aa70fdbf146ec01`. That version matches the installed mise Codex. The pinned Rust toolchain is `1.99.1`. The reference is Claude Code 2.1.337 in Ghostty. [Official Codex release](https://github.com/openai/codex/releases/tag/rust-v0.174.0) · [Upstream build instructions](https://github.com/openai/codex/blob/2d42293d1d32079068f1e4ed8aa70fdbf146ec01/docs/install.md)

## Architecture

Three Git patches in `patches/` enable the compact presentation at build time with `CODEX_TUI_COMPACT=1`. The patched code reads the same state Codex uses for its native display. The composer uses the terminal background and shows the effective reasoning effort on its upper rule when it fits. The transcript retains native Markdown, links, code highlighting, diff rendering, collapsed tool activity, selection, and scrolling.

| Modified source under `codex-rs/tui/src/` | Change |
| --- | --- |
| `style.rs` | Compact build switch and transparent submitted prompts |
| `bottom_pane/chat_composer.rs` | Horizontal rules and live reasoning effort |
| `history_cell/session.rs` | Original pixel mark with actual version, model, effort, and directory |
| `history_cell/messages.rs` | Compact user and assistant messages, including streaming |
| `status_indicator_widget.rs` | Compact activity glyph that respects reduced motion |
| `chatwidget/status_surfaces.rs` | Adds Codex's confirmed permissions field when the user has left the status line at its default |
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

Promotion requires exact patch application, an allowlist check, locked stock and compact builds and tests, compact-profile snapshots, and CLI smoke checks. Both builds use the same frozen `Cargo.lock`. Selection rechecks the candidate binary's SHA-256 digest. A patch conflict stops the update. The build ID binds the source commit, patch series, and lockfile digest. An atomic selection file records the active and previous builds. Logs and candidates live under `${XDG_DATA_HOME:-$HOME/.local/share}/codex-tui`. Once a check records a newer upstream release, the launcher selects mise Codex if the custom build is older. Update the official package through mise if its version is also behind. The check does not classify security fixes, so the fallback applies to every newer stable release.

The 0.174.0 release needs a lockfile correction for the workspace's own crate versions. The commit-specific review includes the full diff and both digests. For future releases, `codex-update --review-lockfile` generates a proposal without building. Normal staging stops if an unresolved lockfile needs an unreviewed change. [Cargo.lock review and environment comparison](lockfiles/README.md)

The optional timer only checks for releases. It is shipped disabled. User-level installation:

```bash
install -Dm644 systemd/codex-tui-check.service ~/.config/systemd/user/codex-tui-check.service
install -Dm644 systemd/codex-tui-check.timer ~/.config/systemd/user/codex-tui-check.timer
systemctl --user daemon-reload
systemctl --user enable --now codex-tui-check.timer
```

## Security

The TUI patch series is confined to the files listed above. The separate release-specific lockfile review is confined to `codex-rs/Cargo.lock`. Authentication, subscription routing, agents, tools, system prompts, sandboxing, approval rules, MCP, and persistence are provided by the exact upstream release. The updater keeps the mise installation intact. It scopes build logs to provenance, compilation, tests, and command-help probes. The stock and custom launchers pass arguments and standard streams through to the executable.

## Verification on this machine

| Status | Check |
| --- | --- |
| Passed | Installed versions identified. GitHub blob hashes matched for all eight baseline files. The three patches applied in order with a clean whitespace check and only the approved files changed. |
| Passed | Bash syntax, stock help parity through the launcher, fixture argument, stdin and environment forwarding, exit status, update detection, binary checksum rejection, stale-build rejection, and rollback to stock. |
| Passed | `codex` and `codex-stock` both launched stock Codex 0.174.0 after removing the old TUI alias. |
| Passed | The host staging run cloned the exact tag and installed Rust 1.99.1. The reviewed lockfile passed Cargo's locked resolver for both profiles, with identical hashes. The review and replay fixture passed. |
| Blocked | Rust compilation and tests remain pending. The agent shell could not resolve `api.github.com` for the full retry or `static.crates.io` for the first uncached dependency. |
| Blocked | Fresh pseudo-terminal attempts did not reach both normal startup screens. The stock Codex keyring status probe failed on the desktop socket. The supplied Ghostty screenshots were used for the visual baseline. Systemd unit verification was blocked by restricted socket operations. |
| Pending | Candidate Ghostty captures and live regression checks. No custom binary has been selected. |

Before initial activation, compare clean fixture sessions at narrow and wide terminal sizes. Capture fresh startup, conversation, streaming, compact and expanded tool output, an approval prompt, agent activity, long history, and a resize. Check login status, session resumption, /model and effort controls, a read-only command and a denied write, approval behavior, MCP, skills, hooks, subagents, attachments, slash commands, review, and non-interactive execution. Keep captures in the test workspace and use harmless fixture content. Do not include session or authentication data in logs.

The Codex mark, accents, status labels, approval dialogs, and transcript controls are original to Codex. Native theme colors and Ghostty transparency determine their final appearance. The native scrollback mode keeps its normal composer position, and narrow terminals can omit the mascot or effort label to leave space for the transcript and input. The build and update scripts are intended for this Arch Linux and mise installation. A future release can stop on source, toolchain, signature, or snapshot changes and require review.

The Bash alias backup is `~/.local/state/codex-tui/bashrc.before-alias-cleanup`. Neither `~/codex-frontend-setup/` nor a matching bike-shop demo appeared in the inspected locations. The installed frontend skill was left in its protected path because its files could not be confirmed unchanged since the earlier setup.
