# Releasing

Tags are `yourzip-v<version>`, for example `yourzip-v1.0.0`.

## Version numbers

- A patch release increments the last number: `1.0.1`, `1.0.2`, up to `1.0.9`.
- After `1.0.9` comes `1.1.0`, not `1.0.10`.
- A larger feature or format release moves the middle number: `1.1.0`, `1.2.0`, and so on.

The version lives in `[workspace.package] version` in `Cargo.toml`. The crates, the installers and the app read it from there.

## Steps

1. Change the version in `Cargo.toml`, then run `cargo check --workspace` so `Cargo.lock` follows. Commit both.
2. Tag the commit:

   ```sh
   git tag -a yourzip-v1.0.1 -m "YourZip 1.0.1"
   ```

3. Push the commit and the tag:

   ```sh
   git push origin main --follow-tags
   ```

4. The [release workflow](../.github/workflows/release.yml) builds every download, smoke tests it, and publishes the GitHub release. If the tag was pushed while Actions was unavailable, run the workflow by hand on the tag; it publishes the files the release is missing and never replaces one that is already there.
5. The workflow also rewrites the package manager manifests and uploads them as an artifact. Review that artifact, copy the changes into `packaging/`, and commit them. For the verify page, run `python3 site/update-verify.py yourzip-v1.0.1` and commit the result.
