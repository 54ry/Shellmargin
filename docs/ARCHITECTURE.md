# How Shellmargin works

## Requirements

The prebuilt bundle needs Linux x86-64, Bash, coreutils, util-linux (`flock`), Git, curl, tar and xz, and about 700 MiB of disk. Its executables are statically linked against musl, so they don't depend on the distribution's C library or OpenSSL.

A source build needs Linux x86-64 with glibc, about 20 GiB of free disk and 8 GiB of RAM. Install these with your package manager: Bash, coreutils, findutils, util-linux (`flock`), Git, curl, jq, ripgrep, rustup, a C and C++ toolchain, Clang and libclang, CMake, pkg-config, Make, Perl, protoc, binutils, the OpenSSL, ALSA and libcap development headers, and Bubblewrap with unprivileged user namespaces.

```bash
# Arch
sudo pacman -S --needed base-devel git curl jq ripgrep rustup clang cmake protobuf openssl alsa-lib libcap bubblewrap
# Debian and Ubuntu (install rustup from rustup.rs)
sudo apt install build-essential git curl jq ripgrep clang libclang-dev cmake pkg-config protobuf-compiler libssl-dev libasound2-dev libcap-dev bubblewrap
```

rustup fetches the Rust version that upstream pins. `SHELLMARGIN_BUILD_JOBS` overrides the job count, which otherwise allows about 2 GiB per job.

## Install, update and recover

`./install.sh` links the three commands into `~/.local/bin`. The checkout must stay where it is. It also moves state from the older `codex-tui` names.

`bin/prebuilt` pins a bundle for the checkout: its build ID, the frozen `Cargo.lock` digest, the download URL and the archive's SHA-256. `shellmargin-update` first recomputes the build ID from the checkout's patches, lockfile review and scripts. If that matches, it downloads the archive over HTTPS and refuses it unless the SHA-256 matches. It accepts only regular files in one top-level folder, then checks each executable against the bundle's verification record and runs the version smoke tests before selecting it. A failed download, a digest mismatch or a failed check leaves the current selection in place. If the pin is from other inputs, for example after a local patch change, it builds from source instead. `--bundle FILE` installs the same pinned archive from a file, and `--source` always builds.

The bundle comes from `.github/workflows/binary.yml`. It fetches the pinned upstream commit, configures musl with upstream's own `install-musl-build-tools.sh` from that commit, and runs `release/build-static.sh`. That script applies the reviewed lockfile and patches through `checks/patches`, verifies the musl V8 archive against upstream's trusted checksums and builds the three executables for `x86_64-unknown-linux-musl`. It also checks that they are static and smoke-tests them. `release/notices.sh` runs cargo-deny against `release/deny.toml`, which is upstream's license allow list. It writes `THIRD_PARTY_NOTICES.txt` from cargo-about, the crates' NOTICE files, the license files of bundled C and C++ sources (V8 and its third-party code, OpenSSL, bzip2, zstd, jemalloc, Oniguruma, aws-lc) and the static musl, libcap and OpenSSL. For each MPL-2.0 crate it links the exact source, after checking that the crates.io archive hashes to its `Cargo.lock` checksum or that the locked Git commit holds the crate at that version. `release/package.sh` writes the archive and the `prebuilt` pin, the workflow attests the archive's build provenance, and the archive goes on a draft release.

`shellmargin-update --source` fetches the pinned upstream commit, applies the reviewed `Cargo.lock` and the patches, builds the CLI and its two helpers, smoke-tests them in a clean home, and then selects them. If a build fails or is interrupted, the previous selection stays in place. `--check` reports newer upstream releases without changing anything. `--rollback` and `--stock` work offline. If the selected bundle fails its checksum, the launcher falls back to stock Codex and prints why. `./install.sh --uninstall` removes the links and `~/.local/share/shellmargin`. Codex config, login and sessions stay.

Official Codex is found on `PATH`, or in mise's install directory. Set `SHELLMARGIN_STOCK` to an absolute path to choose another one.

## Patches

The six patches in `patches/` change only the TUI files listed in `patches/paths`. Each changed file carries an Apache-2.0 modification notice. The compact profile is compiled in with `CODEX_TUI_COMPACT=1`:

1. A transparent composer.
2. The header and a compact conversation layout.
3. The confirmed permission mode in the footer.
4. Layout alignment.
5. The modification notices.
6. The Shift+Tab cycle. It applies Codex's built-in Read Only, Ask for approval and Approve for me presets through the same path as the permission shortcut, then Codex's Plan mode. The permission catalog is fetched quietly when a session starts. `/permissions`, `/plan` and configurable keybindings are unchanged.

Auth, tools, sandboxing, approvals, MCP, skills, plugins, hooks, subagents and session storage all stay upstream code.

The launcher adds MCP servers with `-c` overrides, so nothing is written to your config. Cua Driver gets only the display and accessibility variables it needs. GitHub uses `bearer_token_env_var` with the token from `gh auth token`. Codex's default shell environment policy drops `*TOKEN*` variables from the commands it runs.

## Maintenance

`bin/upstream` pins the reviewed upstream commit. `shellmargin-update --verify` also runs the upstream TUI, CLI and Linux sandbox suites and the compact tests before building. It needs about 75 GiB and disk-backed temporary storage under `/var/tmp` or `SHELLMARGIN_TEST_TMPDIR`. Logs are in `~/.local/share/shellmargin/logs`. To move to a new upstream release, run `shellmargin-update --review-lockfile VERSION`, review it as described in [LOCKFILE-REVIEW.md](LOCKFILE-REVIEW.md), port the patches, update the pin and run `--verify`. The weekly upstream workflow reports when a new release needs this.
