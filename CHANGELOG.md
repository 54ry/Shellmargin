# Changelog

## v0.2.0

- Prebuilt install: `shellmargin-update` downloads a static Linux x86-64 bundle (musl) and checks it against the SHA-256 pinned in the checkout, instead of compiling Codex for 15 minutes to an hour. No build tools are needed.
- `--source` builds from source as before, and `--bundle FILE` installs the pinned archive from a downloaded file.
- The bundle ships `THIRD_PARTY_NOTICES.txt` for every linked crate and bundled native library. cargo-deny checks the licenses against upstream Codex's allow list.
- A GitHub Actions workflow builds the bundle with upstream's own musl toolchain setup, attests its provenance and drafts the release.

## v0.1.0

- Compact profile for the Codex 0.174.0 TUI: smaller header, transparent composer, live reasoning effort, and the confirmed permission and approval mode in the footer.
- Shift+Tab cycles Manual, Accept edits, Auto and Plan, using Codex's own permission presets and Plan mode.
- New sessions add Cua Driver (desktop and browser) and GitHub's MCP server when they are available and not already configured.
- Installs next to official Codex as `shellmargin`, with a verified build bundle, offline rollback, stock fallback and clean uninstall.
- Memory-aware build jobs and `shellmargin-update --clean` for smaller machines.
- Renamed from Claude-Style-Codex. The installer moves the old `codex-tui` commands and state.
