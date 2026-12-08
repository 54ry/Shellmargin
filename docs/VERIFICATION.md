# Verification record

## v0.1.0, 2026-12-07

Codex 0.174.0 (`2d42293d1d32079068f1e4ed8aa70fdbf146ec01`), Rust 1.99.1, Arch Linux x86-64, 24 cores and 30 GiB RAM.

**Clean source build.** `shellmargin-update --verify` ran from an empty state directory with no Cargo, V8 or target cache. It fetched every Rust, Git and V8 input. The upstream TUI suite passed, with 6 or 7 shared-process failures that passed when rerun alone, as upstream nextest does. So did the CLI suite (15 isolated retries), the Linux sandbox suite, the four compact tests and the locked release build. The first attempt found an updater bug: a passing isolated retry was missed when the test printed terminal output on the same line. That is fixed. The final run reused the downloaded inputs and debug artifacts, and its release build took 15 minutes with 16 jobs. A normal build without tests uses about 16 GiB (11 GiB release target, 5 GiB Cargo cache). The release workflow's isolated install smoke test (install, activate, version, rollback to stock, uninstall) passed against this bundle.

**Patch series.** All six patches and the reviewed lockfile apply at the pinned commit (`checks/patches`). Only the thirteen files in `patches/paths` change, and each carries the modification notice. With the compact profile compiled in, the new mode-cycle test passes alongside the upstream permission-shortcut and Shift+Tab plan-mode tests.

**Shell checks.** `checks/{install,launchers,updater,lockfile}.sh` pass: conflicts, repeat install, migration from the `codex-tui` layout, the concurrency lock, argument and exit-status forwarding, default integrations and their opt-outs, corrupt bundles and selection, rollback and uninstall.

**Live features** (compact build, real account, `shellmargin exec` in a disposable Git project):

| Feature | Result |
| --- | --- |
| Skills | A project skill in `.agents/skills` was found and used. Plugin-provided skills were listed. |
| MCP | GitHub's MCP server returned the signed-in login. Cua Driver read the cursor position and moved the pointer. |
| Approvals | GitHub `create_issue` was held for approval and rejected by non-interactive exec, so no issue was created. Read-only tools ran without prompting. |
| Hooks | `SessionStart`, `UserPromptSubmit` and `PreToolUse` command hooks each fired. |
| Subagents | A spawned subagent returned its reply. Inside `--ephemeral` exec runs, the first spawn fails because there is no saved rollout, which is upstream behavior. |
| Plugins | Plugin marketplaces and enabled plugins load. `plugin list` hangs on its remote marketplace fetch in stock 0.174.0 as well. |

**Shift+Tab** in the real TUI (tmux, 120×40): Approve for me → Plan (Plan model and footer indicator) → Read Only → Ask for approval → Approve for me. The footer showed each mode, and Codex printed its own "Permission selection requested" notice for every step.

**Upgrade.** Upstream's newest stable release is still 0.174.0, so an upgrade between two upstream versions can't be run yet. The weekly upstream workflow reports when 0.175 arrives. On this machine the installer moved the v0.1.0-candidate state and commands to the new names. The launcher then switched from the candidate bundle to the new build, rolled back offline and switched forward again.

## Earlier 0.174.0 checks

The original build passed the upstream TUI, CLI and Linux sandbox suites. A disposable authenticated session edited a file, ran a check, resumed the conversation and showed the native write approval, and denying it left no file. Stock and compact builds rendered offline at 60×20, 100×30 and 160×45, including a resized Unicode multiline draft.

## Privacy

History was rewritten before publication. The eight terminal text captures, which held subscription details, are gone from every commit, and every commit identity uses the GitHub noreply address. A backup bundle of the original history is kept outside the repository.
