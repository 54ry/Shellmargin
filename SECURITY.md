# Security policy

Report problems in the Shellmargin patches, installer or updater through this repository's private vulnerability reporting. Report upstream behavior to OpenAI. [Upstream security policy](https://github.com/openai/codex/security)

The Rust changes are confined to the presentation files listed in `patches/paths`. Authentication, approvals, sandboxing, tools and session storage are upstream behavior. The installer and updater run as the current user. Build scripts and compilers also run with that user's access. Build only from a trusted checkout and use a clean machine or disposable runner when reviewing new dependencies.

The default updater builds the exact pinned Git commit from OpenAI's repository. That pin identifies source content. GitHub-reported signature status, a cryptographically verified release attestation and a SHA-256 checksum are distinct evidence. Rust and Cargo resolution are pinned, lockfile changes are reviewed per commit, and V8 assets must match digests in the pinned source.

The launcher verifies the CLI and both helper files against the local staging record before executing. This detects missing files and accidental modification. A user or process able to replace both a binary and its record can defeat this check. The launcher makes no network requests of its own. When `gh` is signed in it reads the token with `gh auth token` and passes it to Codex in an environment variable for GitHub's MCP server. Codex's default shell policy keeps that variable out of the commands it runs. Desktop, browser and GitHub tool calls follow Codex's MCP approval rules for the selected permission mode. The application's own network activity follows upstream configuration.
