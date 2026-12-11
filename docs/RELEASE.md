# Shellmargin v0.2.0

Shellmargin now installs in under a minute. `shellmargin-update` downloads a static Linux x86-64 build of the patched Codex 0.174.0 and checks it against the SHA-256 pinned in your checkout, so no compiler, Rust toolchain or 20 GiB build cache is needed. It works on any x86-64 distribution.

- The bundle is built by GitHub Actions from the same pinned upstream commit, reviewed lockfile and six patches as a source build, using upstream Codex's own musl toolchain setup. Its build provenance is attested.
- `THIRD_PARTY_NOTICES.txt` covers every linked Rust crate, the crates' NOTICE files, and the bundled C and C++ code (V8, ICU, OpenSSL, musl and others). cargo-deny checks every license against upstream Codex's allow list.
- `shellmargin-update --source` still builds from source, and `--bundle FILE` installs the pinned archive from a downloaded file.

See the [README](../README.md) to install. [Verification record](VERIFICATION.md)

## Publication

The archive's digest has to be committed before users can install it, so a release takes two commits: the one the workflow builds, and one that pins its output. Only `bin/prebuilt` may differ between them, because the build ID covers the patches, lockfile review and the updater scripts.

1. Push the release commit to `main`, then build the draft. This takes about an hour.

   ```bash
   repo=54ry/Shellmargin tag=v0.2.0
   gh workflow run binary.yml --repo "$repo" --ref main -f tag="$tag"
   gh run watch --repo "$repo" "$(gh run list --repo "$repo" --workflow binary.yml --limit 1 --json databaseId --jq '.[0].databaseId')"
   ```

2. Download the draft's files, verify the provenance and read the notices. Reading the notices is the owner's call: check that nothing in them restricts redistribution.

   ```bash
   mkdir -p /tmp/release && cd /tmp/release
   gh release download "$tag" --repo "$repo"
   sha256sum --check SHA256SUMS
   gh attestation verify "shellmargin-$tag-linux-x86_64.tar.xz" --repo "$repo"
   less THIRD_PARTY_NOTICES.txt
   ```

3. Pin the bundle, then install it in a throwaway home before anyone else can.

   ```bash
   cd ~/Projects/Codex_TUI
   cp /tmp/release/prebuilt bin/prebuilt
   git add bin/prebuilt && git commit -m "Pin the $tag prebuilt bundle"
   test_home=$(mktemp -d)
   export SHELLMARGIN_DATA_DIR="$test_home/data"
   HOME=$test_home bin/shellmargin-update --bundle "/tmp/release/shellmargin-$tag-linux-x86_64.tar.xz"
   HOME=$test_home bin/shellmargin --version
   unset SHELLMARGIN_DATA_DIR
   rm -rf "$test_home"
   ```

4. Tag the pinning commit, push it and publish. The download URL works once the release is published.

   ```bash
   git tag -a "$tag" -m "Shellmargin $tag" && git push origin main "refs/tags/$tag"
   sed -e '/^## Publication/,$d' -e '1d' \
     -e "s|(../README.md)|(https://github.com/$repo/blob/$tag/README.md)|" \
     -e "s|(VERIFICATION.md)|(https://github.com/$repo/blob/$tag/docs/VERIFICATION.md)|" \
     docs/RELEASE.md > release-notes.md
   gh release edit "$tag" --repo "$repo" --notes-file release-notes.md --draft=false --prerelease
   ```

5. Check the public path from a fresh clone: `git clone`, `./install.sh` and `shellmargin-update` in a throwaway home.

Any later change to the patches, the lockfile review or `bin/{shellmargin-update,common,lockfile,upstream}` changes the build ID. Until a new bundle is pinned, `shellmargin-update` then says the pin is stale and builds from source.
