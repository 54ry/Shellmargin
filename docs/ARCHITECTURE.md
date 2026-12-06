# Install and maintain the compact TUI

## Install

The experimental source distribution targets Linux x86-64 with glibc. Required tools are Bash, GNU coreutils and findutils, util-linux (`flock`), Git, curl, jq, ripgrep, rustup, a C and C++ toolchain, Clang and libclang, CMake, pkg-config, Make, Perl, protoc and binutils. Install OpenSSL and ALSA development headers, libcap development files, and a working system Bubblewrap with unprivileged user namespaces. Install these through your distribution's package manager. Allow roughly 70 GiB of disk space for a full build and test run. The ordinary build skips the maintainer's Rust test suites and needs less space. Cold build size and timing on other distributions are unverified.

Review a trusted project checkout and run `./install.sh`. It makes links in `~/.local/bin` and preserves any existing `codex` entry. The checkout must stay at its installed location. If the directory is absent from your `PATH`, use the full paths shown in the README or add it yourself. Run `codex-update` to build and select the reviewed source, then `codex-tui` to launch it.

Official Codex can be installed separately by any method that puts its executable on `PATH`. The stock launcher honors the legacy direct mise location, skips this project's launchers, and otherwise searches `PATH`. Set `CODEX_TUI_STOCK` to an absolute path if a version-manager or account wrapper obscures the desired executable. Select a matching version of stock Codex before using it on the same sessions if configuration compatibility matters. The installer and updater leave Codex authentication and session files alone.

## Update, recover and uninstall

```bash
codex-update --check
git pull --ff-only
codex-update
codex-update --rollback
codex-update --stock
```

`--check` reports the newest stable upstream release and the version reviewed for this checkout. A new upstream release does not change the selection. Review project changes before running the updater from a newer checkout. The updater stages the CLI and both version-matched helpers, checks the executables in a clean home, then selects them atomically. Failed or interrupted builds leave the prior selection in place. Rollback checks the previous bundle and falls back to stock if it cannot use that bundle. Both commands work offline. An invalid selection or bundle also triggers stock at launch and prints a reason. If stock is missing, the launcher exits with code 127.

Run `./install.sh --uninstall` from the original checkout after closing compact sessions. It removes the checkout's command links and project build data, including the cache. It also removes the original installer's exact Bash function if present. Review a modified legacy function manually before uninstalling. The checkout, official Codex, and Codex account and session data remain available. Start a new shell after removing legacy Bash integration.

## How it works

Four functional patches change the nine Rust files in [patches/paths](../patches/paths). The last patch marks the modified files for Apache-2.0 attribution. The compact profile is compiled with `CODEX_TUI_COMPACT=1`. Ratatui draws the header and composer, preserving terminal background cells. The header shows session-start metadata, the composer shows current reasoning effort, and the default footer reads confirmed permission mode. Narrow terminals can truncate some header metadata. The patch scope leaves upstream auth, tools, sandboxing, approval transport and session storage in upstream code.

`bin/upstream` pins the reviewed commit. `bin/codex-update` checks Git identity, Rust, the lockfile and upstream V8 asset digests, and reuses per-user Cargo and V8 caches. `--verify` runs upstream TUI, CLI and Linux sandbox tests, then the compact snapshots and the locked release build. It needs disk-backed test storage under `/var/tmp` or the directory named by `CODEX_TUI_TEST_TMPDIR`. `--stage` builds without selecting, and `--activate BUILD_ID` is a manual recovery and testing option. Logs are under the project state directory, by default `~/.local/share/codex-tui/logs`. [Lockfile review](LOCKFILE-REVIEW.md)

The scheduled compatibility workflow tries the patch series against the latest stable tag. Updating the commit pin, reviewing dependency changes and passing the full build and runtime checks are maintainer decisions. [Verification record](VERIFICATION.md)
