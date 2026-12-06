# Claude-Style-Codex

I preferred Claude Code’s terminal layout but wanted to keep using Codex. I customized its native Rust TUI with four patches, keeping Codex’s backend and tools. I directed and reviewed the AI-assisted implementation.

## Before & After

| Stock Codex | Claude-Style-Codex |
| --- | --- |
| ![Stock Codex startup](assets/screenshots/stock-startup.png) | ![Claude-Style-Codex startup](assets/screenshots/compact-startup.png) |

## Features

- Compact header and transparent composer with a live reasoning indicator.
- Simpler messages and a footer that shows the current permission mode.
- Uses Codex’s existing tools, approvals and saved sessions.
- Stages updates and can roll back to the official mise installation.

## In Action

![Fixing a calculator and running its tests](assets/screenshots/coding-session.png)

![Codex asking for permission to run a command](assets/screenshots/permission-approval.png)

## Installation & Usage

With Codex installed through mise:

```bash
./install.sh
codex-update --stage
```

[Setup, activation and rollback](docs/ARCHITECTURE.md#installation-and-rollback)

## Status

Pre-release. Tested with Codex 0.174.0 on Arch Linux x86-64 in Ghostty. Installation requires mise and a local build. [Verification record](docs/VERIFICATION.md)

## License

[Apache-2.0](LICENSE). Based on [OpenAI Codex](https://github.com/openai/codex). This independent project has no affiliation with OpenAI or Anthropic.
