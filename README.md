# Claude-Style-Codex

I preferred Claude Code’s terminal layout and wanted to keep using Codex. I built a compact profile for the native Rust TUI with a smaller header, transparent composer, live reasoning effort and the current permission mode. I directed and reviewed the AI-assisted implementation.

| Stock Codex | Compact profile |
| --- | --- |
| ![Stock Codex startup](assets/screenshots/stock-startup.png) | ![Compact Codex startup](assets/screenshots/compact-startup.png) |

![Editing and testing a calculator](assets/screenshots/coding-session.png)
![Native Codex approval prompt](assets/screenshots/permission-approval.png)

## Try it

The v0.1.0 candidate targets **Linux x86-64** and builds from the reviewed Codex 0.174.0 source. Read the [build requirements](docs/ARCHITECTURE.md#install) before starting. The source build takes time and disk space.

```bash
git clone https://github.com/54ry/Claude-Style-Codex.git
cd Claude-Style-Codex
./install.sh
~/.local/bin/codex-update
~/.local/bin/codex-tui
```

The compact build uses the existing Codex login, configuration, tools and sessions. The separate launcher leaves your official `codex` command in place. Run `~/.local/bin/codex-stock` to use an installed official CLI, `~/.local/bin/codex-update --check` to check upstream, or `~/.local/bin/codex-update --rollback` to recover the previous selection. Run `./install.sh --uninstall` from the same checkout to remove the project.

## Status

Experimental and source-only. The compact UI has been exercised on Arch Linux in Ghostty and a test terminal. A clean full source build and upgrade to a second upstream version remain release checks. [Verification record](docs/VERIFICATION.md)

Licensed under [Apache-2.0](LICENSE) and based on [OpenAI Codex](https://github.com/openai/codex). This is an independent project unaffiliated with OpenAI or Anthropic.
