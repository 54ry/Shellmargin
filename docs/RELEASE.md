# Shellmargin v0.1.0

Experimental source prerelease for Linux x86-64 with glibc, pinned to OpenAI Codex 0.174.0. Shellmargin adds a compact terminal layout while using the native Codex application and login. It installs a separate `codex-tui` command with stock fallback and offline rollback.

See the [build requirements and install instructions](ARCHITECTURE.md#install). This release requires local compilation. Support for other Codex versions and redistributable binaries is future work. [Verification record](VERIFICATION.md)

## Source distribution

The [Apache-2.0 license](../LICENSE) matches the upstream copy at the pinned commit. [NOTICE](../NOTICE) retains the OpenAI copyright and Ratatui attribution and MIT text. The patch series places a modification notice in each of the nine modified upstream files. The archive contains Shellmargin's tooling, patches, reviewed lockfile correction, documentation and original screenshots. It ships no compiled dependencies or runtime helpers. Compilation retrieves upstream code and pinned build inputs separately.

Any future binary release needs a linked-dependency inventory, including native V8 components and both helper builds. If packaging Bubblewrap, include its license and meet applicable corresponding-source obligations.

## Publication

Review the sanitized history and preserve the original repository and recovery copy. After approval, create an empty private repository at `54ry/Shellmargin` and push the sanitized release branch as `main`. Run the full [release verification](ARCHITECTURE.md#how-it-works) on a trusted Linux x86-64 runner with network access and at least 75 GiB free. The private candidate branch is `release/v0.1.0`. The installation command points to the final `v0.1.0` tag in `54ry/Shellmargin`.

After full verification passes on the approved commit, create the signed release tag with an established signing key.

```bash
git tag -s v0.1.0 APPROVED_COMMIT -m 'Shellmargin v0.1.0'
git verify-tag v0.1.0
git push origin refs/tags/v0.1.0
git archive --format=tar --prefix=Shellmargin-v0.1.0/ v0.1.0 | gzip -n > Shellmargin-v0.1.0-source.tar.gz
sha256sum Shellmargin-v0.1.0-source.tar.gz > SHA256SUMS
sha256sum -c SHA256SUMS
sed -e '/^## Source distribution/,$d' -e '1d' \
  -e 's|(ARCHITECTURE.md#install)|(https://github.com/54ry/Shellmargin/blob/v0.1.0/docs/ARCHITECTURE.md#install)|' \
  -e 's|(VERIFICATION.md)|(https://github.com/54ry/Shellmargin/blob/v0.1.0/docs/VERIFICATION.md)|' \
  docs/RELEASE.md > release-notes.md
gh release create v0.1.0 Shellmargin-v0.1.0-source.tar.gz SHA256SUMS \
  --repo 54ry/Shellmargin --verify-tag --draft --prerelease --title 'Shellmargin v0.1.0' \
  --notes-file release-notes.md
```

The signed tag identifies the publisher and source commit when verified with a trusted key. SHA-256 checks archive bytes. Recreate the archive from the verified tag to check its relationship to the signed source. Review the draft, then obtain approval to change repository visibility and publish.

Repository description is “A compact Rust terminal interface for OpenAI Codex.” Topics are `terminal`, `tui`, `rust`, `codex`, and `linux`.
