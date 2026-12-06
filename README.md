# Shellmargin

I preferred Claude Code’s terminal layout and wanted to keep using Codex. I built a compact profile for the native Rust TUI with a smaller header, transparent composer, live reasoning effort and the current permission mode. I directed and reviewed the AI-assisted implementation.

| Stock Codex | Compact profile |
| --- | --- |
| ![Stock Codex startup](assets/screenshots/stock-startup.png) | ![Compact Codex startup](assets/screenshots/compact-startup.png) |

![Editing and testing a calculator](assets/screenshots/coding-session.png)
![Native Codex approval prompt](assets/screenshots/permission-approval.png)

## Try it

Shellmargin is experimental and source-only. It targets **Linux x86-64** and pins Codex 0.174.0. Read the [build requirements](docs/ARCHITECTURE.md#install) before starting. Building takes time and disk space.

```bash
git clone --branch main https://github.com/54ry/Shellmargin.git
cd Shellmargin
./install.sh
~/.local/bin/codex-update
~/.local/bin/codex-tui
```

The compact build uses the existing Codex login, configuration, tools and sessions. The separate launcher leaves your official `codex` command in place. Run `~/.local/bin/codex-stock` to use an installed official CLI, `~/.local/bin/codex-update --check` to check upstream, or `~/.local/bin/codex-update --rollback` to recover the previous selection. Run `./install.sh --uninstall` from the same checkout to remove the project.

## Status

The earlier verified build was tested on Arch Linux in Ghostty and a test terminal. Shell, installer, patch application, and lockfile checks cover the revised source. Full compilation and the formal v0.1.0 release remain pending. [Verification record](docs/VERIFICATION.md)

Licensed under [Apache-2.0](LICENSE) and based on [OpenAI Codex](https://github.com/openai/codex). This is an independent project unaffiliated with OpenAI or Anthropic.
