# Claude-Style-Codex

A Claude-inspired terminal interface for OpenAI Codex, built with presentation-only Rust patches and verified against upstream releases.

> **Unofficial project.** Claude-Style-Codex is independently developed and is unaffiliated with OpenAI or Anthropic. The layout was implemented in Codex’s Rust TUI with original assets. [OpenAI Codex](https://github.com/openai/codex) is licensed under Apache-2.0.

The updater applies the patch series to the exact upstream release, builds with its pinned Rust toolchain and locked dependencies, and stages the tested result beside the official mise binary. Use `codex-stock` to run the official binary at any time.

**Pre-release.** A debug preview is in use. See the [verification record](docs/VERIFICATION.md) for release and activation status.

## Before and after

Codex 0.174.0, 100×30, idle (blank rows condensed).

```text
STOCK                                          CLAUDE-STYLE-CODEX
  >_ OpenAI Codex (v0.174.0)                    ▄█████▄   OpenAI Codex v0.174.0
     ~/projects/demo                           ██▄▀█████  GPT-6.2-Sol with high effort · [plan redacted]
                                               ▀█▄██▄▄▄▀  ~/projects/demo
  To get started, describe a task or try…
  /init - create an AGENTS.md file …
  /status - show current session …
  …
────────────────────────────────               ──────────────────────── ◕ high · /model ─
› Ask Codex to do anything                     ❯ Ask Codex to do anything
────────────────────────────────               ───────────────────────────────────────────
  GPT-6.2-Sol high · ~/projects/demo             Workspace · GPT-6.2-Sol high · ~/projects/demo
  ← for agents · ? for shortcuts                 ← for agents · ? for shortcuts
```

A turn with tool use (tool activity collapsed; F4 expands it):

```text
❯ Run ls and wc -l math_utils.py, then reply with one short sentence.

▸ Worked for 4s • 12:06 AM

◆ ls listed math_utils.py, and wc -l counted 2 lines.

────────────────────────────────────────────────────── ◕ high · /model ─
❯ Ask Codex to do anything
────────────────────────────────────────────────────────────────────────
  Read Only · GPT-6.2-Sol high · ~/projects/demo · Run ls and count lines
```

More captures, including the native approval prompt and a denied write, are in [`assets/`](assets/).

## Features

Implemented and exercised on the verified platform:

- Compact three-row header with an original Codex mark, version, model, reasoning effort, subscription plan and directory, all from live session state.
- Transparent composer between thin rules; no filled input or prompt backgrounds.
- `❯` prompt and unboxed submitted messages; `◆` reply marker; animated `◇◈◆` activity glyph (static with reduced motion).
- Reasoning-effort indicator on the composer rule (`○ ◔ ◑ ◕ ●` plus `/model` hint), updated when effort changes.
- Permission mode in the default footer, from Codex's confirmed state.
- No onboarding command list or large empty-state animation.
- Everything else is native Codex: bottom-anchored fullscreen transcript, collapsible and expandable tool output, approvals, sandboxing, sessions, `/model`, MCP, skills, plugins, hooks, subagents, `exec`.

## Architecture

```text
 official release tag ──verify (tag→commit pin, GitHub signature/attestation)──┐
                                                                               ▼
                          ┌──────────── test tree ────────────┐   ┌──────── release tree ─────────┐
 patches/000[1-4]*.patch ─┤ workspace version 0.0.0 (as CI)   │   │ tag as published               │
 lockfiles/<commit>.patch │ upstream Cargo.lock, --locked     │   │ reviewed Cargo.lock, --locked  │
                          │ stock tests → apply patches →     │   │ stock build → help parity with │
                          │ compact snapshot tests            │   │ mise → apply patches → compact │
                          └───────────────┬───────────────────┘   │ build → scope + help checks    │
                                          └──────────────►────────┴──────────────┬─────────────────┘
                                                                                 ▼
             ~/.local/share/codex-tui/releases/<version>_<commit>_<inputs>/{codex,verified}
                                                                                 │ codex-update --activate ID
                                                                                 ▼
        codex ─► selected verified build (SHA-256 rechecked) ─► falls back to mise Codex when stale
        codex-stock ─► mise Codex (always)        codex-preview ─► unverified preview build
```

The patches are gated on a build-time constant (`CODEX_TUI_COMPACT=1`) and touch nine files under `codex-rs/tui/src/`. The updater rejects any patch that changes another path. Details: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [docs/LOCKFILE-REVIEW.md](docs/LOCKFILE-REVIEW.md).

## Security model

- Authentication, model routing, tools, sandboxing, approvals, MCP and persistence are the unmodified upstream code. The patches change rendering only and are allowlisted by path.
- Source provenance is checked against GitHub's tag and commit data, release attestations or verified signatures, and a pinned commit for the initial release.
- Dependencies come from the release's own `Cargo.lock` with `--locked`. The one reviewed lockfile change (workspace version fields only) is stored with both digests. Prebuilt V8 is checked against the release's checksum files.
- Builds run with a cleared environment and their own Cargo home. Nothing compiles at launch; launchers only `exec` a binary whose SHA-256 matches its verification record.
- A customized build older than the newest upstream release is not launched; `codex` falls back to the official binary.
- No credentials are read, copied or proxied. See [SECURITY.md](SECURITY.md).

## Supported platforms and verified versions

| Component | Verified |
| --- | --- |
| OS | Arch Linux (Omarchy), x86_64, glibc |
| Codex | 0.174.0 installed by mise |
| Rust | 1.99.1 via rustup (the release's pinned toolchain) |
| Terminal | Ghostty, tmux (captures) |

Other Linux distributions may work but are untested. macOS and Windows are not supported.

## Installation

Requirements: Codex installed through mise, `rustup`, `git`, `curl`, `jq`, `rg`, `gh` (for release attestations), `flock`, and about 30 GB of free disk for the build cache.

```bash
git clone https://github.com/54ry/Claude-Style-Codex.git
cd Claude-Style-Codex
./install.sh              # links codex, codex-stock and codex-update into ~/.local/bin
codex-update --stage      # verifies, tests and builds a candidate and prints its build ID
```

## Usage

| Command | Purpose |
| --- | --- |
| `codex` | Selected verified Claude-Style-Codex build, with official mise Codex as the fallback |
| `codex-stock` | Official mise Codex, always |
| `./bin/codex-preview` | Run a locally prepared, unverified debug preview |
| `codex-update --check` | Record the latest stable upstream release |
| `codex-update --stage` | Build and verify a candidate without selecting it |
| `codex-update --activate ID` | Select a verified candidate (after your review) |
| `codex-update` | Stage the latest release and promote it automatically if the patch series is unchanged since your last activation |
| `codex-update --rollback` | Select the previous verified build, or mise Codex |
| `codex-update --stock` | Select mise Codex immediately |
| `codex-update --review-lockfile` | Produce a lockfile review proposal for a new release (no build) |

### Activation, updates and rollback

1. Run `codex-update --stage`. Open the printed candidate path directly in Ghostty and review startup, a conversation, an approval prompt and terminal resizing.
2. Run `codex-update --activate BUILD_ID` with the printed ID. Run `./install.sh --bash` so interactive Bash prefers the launcher over mise's wrapper. Open a new Bash shell and check `type -a codex` and `codex --version`.
3. Update the official package with mise as usual, then run `codex-update`. A patch conflict, unexplained lockfile change, failed test or missing provenance stops promotion. The launcher uses the official binary if the selected build is stale.
4. Run `codex-update --rollback` to select the previous verified build when it is current. Run `codex-update --stock` to select the official binary immediately.

## Regression testing

- Upstream tests (`codex-tui`, `codex-cli`, `codex-linux-sandbox`) run in upstream CI's configuration: 8 MiB test stack, workspace version `0.0.0`, `--locked`, `--no-fail-fast`. A test that fails in the shared libtest process is rerun once alone and must pass, as with upstream's nextest isolation and retry. Every retry is logged.
- Compact snapshot tests cover the header, the composer rules and effort label, narrow widths, and transparency.
- The candidate's `exec`, `resume`, `mcp` and `plugin` help must match the stock build, which must match the installed official release.
- `checks/launchers.sh`, `checks/lockfile.sh` and `checks/updater.sh` test the shell tooling; `checks/visual.sh BINARY OUTDIR [--conversation]` captures live sessions in tmux at several sizes.

## Known limitations

- Linux x86_64 only, tied to a mise-managed Codex.
- Each new upstream release needs a local build (about 30–60 minutes on 24 cores) and may need patch or lockfile review.
- The effort indicator sits on the composer's top rule instead of a separate row, which keeps Codex's composer geometry intact.
- The update check does not classify security releases; any newer upstream release disables a stale customized build.
- The header shows the plan and effort from session start; the composer rule and footer show live values.

## Roadmap

See [ROADMAP.md](ROADMAP.md) for planned work (portable installer, more platforms, themes, CI compatibility checks, release attestations, more rendering tests) and the public-release checklist.

## Attribution

Claude-Style-Codex builds on OpenAI Codex, Copyright 2025 OpenAI, licensed under Apache-2.0. The patches in `patches/` modify OpenAI Codex source files and use the same license. Claude and Claude Code are trademarks of Anthropic. OpenAI and Codex are trademarks of OpenAI. [OpenAI Codex](https://github.com/openai/codex) · [LICENSE](LICENSE) · [NOTICE](NOTICE)
