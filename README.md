# Shellmargin

A compact terminal interface for OpenAI Codex. I like Claude Code's terminal layout and wanted it for Codex, so this patches the native Rust TUI with a smaller header, a transparent composer, live reasoning effort, the current permission mode in the footer and a Shift+Tab mode cycle. Your Codex login, config, tools and sessions are used as they are. I directed and reviewed the AI-assisted implementation.

| Stock Codex | Shellmargin |
| --- | --- |
| ![Stock Codex startup](assets/screenshots/stock-startup.png) | ![Shellmargin startup](assets/screenshots/compact-startup.png) |

![Editing and testing a calculator](assets/screenshots/coding-session.png)
![Native Codex approval prompt](assets/screenshots/permission-approval.png)

## Install

Linux x86-64, any distribution. You need Git, curl, tar and xz, which almost every distribution already has.

```bash
git clone https://github.com/54ry/Shellmargin.git
cd Shellmargin
./install.sh            # links shellmargin, shellmargin-update, shellmargin-stock into ~/.local/bin
shellmargin-update      # downloads the prebuilt Codex 0.174.0 bundle and checks it
shellmargin
```

`shellmargin-update` downloads a static build that GitHub Actions compiled from the same pinned source, lockfile and patches. It installs only if the archive matches the SHA-256 recorded in your checkout. Your official `codex` command is left alone, and `shellmargin-stock` runs it.

To compile it yourself instead, install [the build tools](docs/ARCHITECTURE.md#requirements) and run `shellmargin-update --source`. That takes 15 minutes to an hour, about 20 GiB of free disk and 8 GiB of RAM. `shellmargin-update --clean` frees the build cache afterwards.

## Modes

Shift+Tab cycles through Codex's own modes, as it does in Claude Code:

| Step | Codex mode | What it does |
| --- | --- | --- |
| Manual | Read Only | Asks before editing files or running commands that write. |
| Accept edits | Ask for approval | Edits and runs commands in the workspace. Asks before network access or writes elsewhere. |
| Auto | Approve for me | Codex's automatic reviewer approves or denies each request for you. |
| Plan | Plan mode | Plans before changing anything. Keeps the permissions of the previous step. |

`/permissions` still offers every mode, including Full Access. Managed requirements can hide steps.

## Desktop, browser and GitHub

Each new session adds these as MCP servers, unless your Codex config already defines a server with the same name:

- **Desktop and browser**: [Cua Driver](https://cua.ai/docs/cua-driver/guides/codex) (`cua-driver` on `PATH`) can see and operate desktop apps and browser pages.
- **GitHub**: GitHub's MCP server, signed in with your `gh` login. It reads and manages repositories, issues, pull requests and Actions.

Codex asks before a call the tool doesn't declare read-only or harmless, in Manual and Accept edits. In Auto they go to the reviewer, and Full Access runs them without asking. Codex keeps the GitHub token out of the shell commands it runs. Set `SHELLMARGIN_INTEGRATIONS=0` to start without these servers.

## Update and uninstall

```bash
git pull --ff-only && shellmargin-update    # install and select the new version
shellmargin-update --rollback               # back to the previous build, offline
shellmargin-update --stock                  # use official Codex
./install.sh --uninstall
```

More in [how it works](docs/ARCHITECTURE.md) and the [verification record](docs/VERIFICATION.md).

Licensed under [Apache-2.0](LICENSE), based on [OpenAI Codex](https://github.com/openai/codex). Shellmargin is an independent project, not affiliated with OpenAI or Anthropic.
