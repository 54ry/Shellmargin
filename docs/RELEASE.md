# Shellmargin v0.1.0

First source release of Shellmargin, a compact terminal interface for OpenAI Codex 0.174.0 on Linux x86-64. It builds locally from the pinned upstream source with the reviewed lockfile and the six patches. It installs next to official Codex and uses your existing Codex login, config and sessions.

- Compact header, transparent composer, live reasoning effort and permission mode in the footer.
- Shift+Tab cycles Manual, Accept edits, Auto and Plan with Codex's own modes.
- Desktop, browser and GitHub tools through Cua Driver and GitHub's MCP server when available.

See the [README](../README.md) to install. Only source is published. Binaries wait until the linked third-party notices are inventoried. [Verification record](VERIFICATION.md)

## Publication

Run from a clean checkout of the verified commit. Use `git tag -s` instead if you have a signing key.

```bash
repo=54ry/Shellmargin
git tag -a v0.1.0 -m 'Shellmargin v0.1.0'
git push origin refs/tags/v0.1.0
git archive --format=tar --prefix=shellmargin-v0.1.0/ v0.1.0 | gzip -n > shellmargin-v0.1.0-source.tar.gz
sha256sum shellmargin-v0.1.0-source.tar.gz > SHA256SUMS
sed -e '/^## Publication/,$d' -e '1d' \
  -e "s|(../README.md)|(https://github.com/$repo/blob/v0.1.0/README.md)|" \
  -e "s|(VERIFICATION.md)|(https://github.com/$repo/blob/v0.1.0/docs/VERIFICATION.md)|" \
  docs/RELEASE.md > release-notes.md
gh release create v0.1.0 shellmargin-v0.1.0-source.tar.gz SHA256SUMS --repo "$repo" \
  --verify-tag --draft --prerelease --title 'Shellmargin v0.1.0' --notes-file release-notes.md
```

The owner decides when the repository becomes public and when the draft is published. A future binary release needs a full inventory of linked Rust crates and native inputs, including the Rusty V8 archive (Chromium, ICU) and any packaged Bubblewrap (LGPL).
