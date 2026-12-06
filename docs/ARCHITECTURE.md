# Implementation and setup

Claude-Style-Codex applies four Git patches to OpenAI Codex `rust-v0.174.0` at `2d42293d1d32079068f1e4ed8aa70fdbf146ec01`. The patches enable the compact profile through `CODEX_TUI_COMPACT=1`.

| Patch | What it changes |
| --- | --- |
| 0001 | Composer, submitted prompt styling and compact-profile switch |
| 0002 | Startup header, assistant messages and activity indicator |
| 0003 | Confirmed permission mode in the default status line |
| 0004 | Three-row header, live composer effort, prompt glyphs and compact startup |

The nine changed files are listed in [patches/paths](../patches/paths). The TUI reads the existing session, reasoning and permission state. Ratatui cells use the terminal background, so the terminal controls opacity. Tool calls, approvals, transcript scrolling, auth and session storage use upstream Codex.

## Installation and rollback

Install the matching stable Codex through mise. You also need `rustup`, `git`, `curl`, `jq`, `rg`, `flock` and `gh` for release attestations. The 0.174.0 build and test cache used about 66 GiB. Allow roughly 70 GiB of disk space. Get the repository and stage the build.

```bash
git clone https://github.com/54ry/Claude-Style-Codex.git
cd Claude-Style-Codex
./install.sh
codex-update --stage
```

The updater prints the candidate's build ID and binary path. Open that binary directly and review startup, a tool call, an approval prompt and resize. When ready, select the printed ID and enable the Bash launcher.

```bash
codex-update --activate BUILD_ID
./install.sh --bash
```

Open a new Bash shell, then run `type -a codex` and `codex --version`. The installer adds links under `~/.local/bin` and stops if unrelated commands already exist there. The Bash function gives the launcher priority over mise's wrapper. `codex-stock` always runs the official installation. `codex-update --rollback` restores the previous eligible build or mise, and `codex-update --stock` selects mise immediately.

For updates, install the current stable release through mise first and run `codex-update`. The updater can promote automatically once a build has been manually activated, provided the patch digest is unchanged and the lockfile conditions still match. `codex-update --check` only records the latest stable version. The optional `codex-tui-check.timer` is shipped disabled.

## Verification pipeline

The updater checks the tag, fetched commit and release provenance. The initial version also has a hard-coded commit pin. Registry dependencies stay locked, and V8 binaries are checked against checksums in the pinned source tree. [Lockfile review](LOCKFILE-REVIEW.md)

The test worktree uses the upstream lockfile and workspace version `0.0.0`, as in upstream CI. The updater runs stock TUI, CLI and Linux sandbox tests before applying the four patches and running compact snapshots. It uses an 8 MiB test stack and reruns individual shared-process failures in isolation. The CLI tests copy a large debug executable, so their `TMPDIR` is disk-backed under `/var/tmp`. Linux sandbox fixtures use a separate directory under `/tmp` to match upstream's writable roots.

The release worktree uses the published version and reviewed lockfile. Stock and compact builds must report the same version and match `exec`, `resume`, `mcp` and `plugin` help. Patch scope, modes and whitespace are checked. The final bundle includes the unchanged `codex-exec-server` and `codex-code-mode-host` binaries from the matching mise installation. Activation checks all three SHA-256 digests.

The build ID binds the source commit, patch series, lockfile and pipeline digests. Candidates and logs live under `~/.local/share/codex-tui`. Selection is atomic and stores the previous build. The launcher falls back to mise when a candidate is incomplete or older than a recorded upstream release. The launcher performs no network requests.

`checks/visual.sh BINARY OUTPUT_DIR --conversation` uses a disposable project, an isolated mount with native keyring auth, an embedded app server, and a private tmux pane. Prompts are passed as launch arguments. The only automated keystroke denies the approval prompt in the verified test pane. [Verification record](VERIFICATION.md)
