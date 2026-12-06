# Roadmap

Nothing here is implemented yet.

## Next
- Complete a release-verified staging run with the fixed pipeline and activate it after review.
- Automated upstream release compatibility check: CI applies the series to each new stable tag and reports conflicts.
- Additional rendering regression tests: full-frame compact snapshots for conversation, tool activity, approvals and narrow widths.
- Improved update notifications: distinguish security releases where upstream labels them; desktop notification with the staging command.

## Later
- Portable one-command installer that does not assume mise or Omarchy.
- Multi-platform support: other Linux distributions, then macOS.
- Selectable themes on top of the compact profile.
- CI-built release binaries with build provenance attestations, so users need not compile locally.

## Public-release readiness checklist
- [ ] Release-verified build activated and used for at least one upstream update cycle
- [ ] Full `codex-cli` suite passing in the updater
- [ ] Skills, hooks, plugins, subagents, attachments and `/review` exercised with the compact build
- [ ] Real Ghostty screenshots (sanitized) replacing text captures
- [ ] Installer tested on a clean machine
- [ ] Trademark and attribution review (OpenAI, Anthropic)
- [ ] Security policy contact verified
- [ ] Repository visibility changed deliberately
