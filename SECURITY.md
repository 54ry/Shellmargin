# Security policy

## Scope

Claude-Style-Codex changes only how the Codex terminal UI renders. Security-relevant behaviour (authentication, sandboxing, approvals, tool execution, network access) is upstream OpenAI Codex code and must stay unmodified.

Report vulnerabilities in upstream Codex to OpenAI as described in the [upstream security policy](https://github.com/openai/codex/security). Report problems in this repository's patches, launchers or updater privately through GitHub's "Report a vulnerability" on this repository. Do not open a public issue.

## Guarantees the tooling enforces

- Patches may touch only the allowlisted files in `patches/paths`; the updater rejects any other path, mode change, added or deleted file.
- Source is the exact upstream release commit, checked against GitHub tag/commit data and release attestations or verified signatures.
- Builds use `--locked` dependencies. Lockfile changes require a committed patch plus before/after SHA-256 digests.
- Prebuilt V8 artifacts must match the checksum files in the verified upstream tree.
- Activation checks the bundled CLI and helper SHA-256 digests. The launcher falls back to mise for an incomplete bundle or one older than the latest recorded stable release.
- No credentials are read, copied or proxied. No network access or compilation happens at launch.

## Out of scope / not allowed in contributions

Weakening sandbox or approval defaults, hiding security warnings, telemetry, alternative model providers or agent harnesses, unpinned downloads, and any change outside the TUI presentation layer.
