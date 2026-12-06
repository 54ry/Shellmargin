# v0.1.0 release candidate

First experimental source release of the compact Rust TUI for OpenAI Codex 0.174.0. Target platform is Linux x86-64 with glibc. Installation is user-local and uses the official Codex source, the reviewed lockfile and the patch series in this repository. Two native helpers are built from the same source. The `codex-tui` command uses your existing Codex configuration. Stock Codex remains available separately.

See the [install, update and rollback instructions](ARCHITECTURE.md). This release requires local compilation. Compatibility is pinned to one upstream version. Compressed binaries, binary checksums, and signed binary provenance are deferred until the linked third-party inventory and redistribution obligations are resolved. [Verification record](VERIFICATION.md)

## Publication

- Resolve the historical capture and commit-email disclosures while the repository is private. Any rewrite needs explicit approval, a secure local backup and a separately verified sanitized history.
- Choose an independent project name or confirm the trademark permissions for the existing name. **Shellmargin**, described as “a compact terminal interface for OpenAI Codex,” is a candidate pending name clearance.
- Run `checks` and the manual `Verify source release` workflow on the candidate commit. Set the repository variable `CODEX_RELEASE_RUNNER` to a trusted ephemeral Linux x86-64 runner with at least 75 GiB free and the [build prerequisites](ARCHITECTURE.md#install). Confirm the full Rust tests and clean install smoke pass.
- Once the candidate and its source archive have been approved, tag the reviewed commit and create a draft. Attach only the reviewed source archive and its SHA-256 file. A SHA-256 file checks content equality. A signed tag or signed attestation establishes publisher identity separately.
- Obtain explicit approval for visibility and publication, then publish the source release as a prerelease. Keep maintenance to verified upstream ports, compatibility fixes and security updates.

Suggested repository description is “A compact Rust terminal interface for OpenAI Codex.” Suggested topics are `terminal`, `tui`, `rust`, `codex`, and `linux`.

After the privacy and naming decisions, verify the approved commit is on the private repository's default branch. Run the full workflow there, and review its job log before tagging. With Git signing configured, prepare the draft with the final project name and repository URL.

```bash
repo=54ry/Claude-Style-Codex
git tag -s v0.1.0 APPROVED_COMMIT -m 'v0.1.0 source release'
git verify-tag v0.1.0
git push origin refs/tags/v0.1.0
git archive --format=tar --prefix=codex-tui-v0.1.0/ v0.1.0 | gzip -n > codex-tui-v0.1.0-source.tar.gz
sha256sum codex-tui-v0.1.0-source.tar.gz > SHA256SUMS
sha256sum -c SHA256SUMS
sed -e '/^## Publication/,$d' -e '1d' \
  -e "s|(ARCHITECTURE.md)|(https://github.com/$repo/blob/v0.1.0/docs/ARCHITECTURE.md)|" \
  -e "s|(VERIFICATION.md)|(https://github.com/$repo/blob/v0.1.0/docs/VERIFICATION.md)|" \
  docs/RELEASE.md > release-notes.md
gh release create v0.1.0 codex-tui-v0.1.0-source.tar.gz SHA256SUMS \
  --repo "$repo" --verify-tag --draft --prerelease --title 'v0.1.0' --notes-file release-notes.md
```

Review the draft and request explicit approval for both the visibility change and release publication. After approval, change visibility under the repository's GitHub settings and publish the prerelease.

## License and branding

`LICENSE` matches the pinned upstream Apache-2.0 license. `NOTICE` retains the upstream and Ratatui attributions and the Ratatui MIT text. The final patch puts a modification notice in all nine changed upstream source files. The source archive contains the project patches and tooling, along with the genuine screenshots. It contains no stock Codex binaries, compiled dependencies, V8 payloads or Claude Code assets. The UI derives from Codex source.

A future binary release needs a complete inventory of linked Rust dependencies and native inputs, including the upstream Rusty V8 archive with Chromium, ICU and other components. Review both helper outputs. If packaging Bubblewrap, include the applicable LGPL terms and satisfy corresponding source obligations. Build provenance for a private GitHub repository depends on the account plan. [GitHub artifact attestation availability](https://docs.github.com/en/actions/how-tos/secure-your-work/use-artifact-attestations/use-artifact-attestations#who-can-use-this-feature)

The working name prominently combines two vendors' product marks. Use an independent project name and factual upstream attribution before publication. [Anthropic Trademark Guidelines](https://www.anthropic.com/legal/trademark-guidelines) · [OpenAI Design Guidelines](https://openai.com/brand/)
