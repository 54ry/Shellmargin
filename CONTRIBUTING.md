# Contributing

Keep changes small and in the TUI presentation layer. Use the runtime state Codex already exposes for labels and status. Preserve warnings, approval prompts, and existing configuration. Update the relevant compact snapshot for a visible change. Keep the Apache modification notice in every changed upstream source file.

```bash
for check in checks/{install,launchers,lockfile,updater}.sh; do bash "$check"; done
bin/shellmargin-update --verify
```

Use a disposable Codex home and a minimal reproduction when testing. Include the upstream version, your terminal and its dimensions, and expected versus observed output. Remove account details, keys, paths and session content from reports or captures. Use the [security policy](SECURITY.md) for vulnerabilities.
