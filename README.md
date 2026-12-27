# Hermes Agent Docker image

This repository builds a small derivative of the official Hermes Agent image. The Dockerfile removes the unsupported `neutts` extra from Hermes' shipped facts metadata, and fails closed unless exactly one matching entry is present. It does not modify Hermes source, install dependencies, or deploy the image.

## Build inputs

Each `manifests/vX.Y.Z.yaml` file is an immutable build-input record:

```yaml
upstream_image: nousresearch/hermes-agent:v1.1.0@sha256:33935c28e77a282086c6e976adb9887221b846fa7f8ef775a93b8b5d47f0c84e
dockerfile_commit: REPLACE_WITH_DOCKERFILE_COMMIT
image: ghcr.io/heliosquasar/hermes-agent
tag: v1.1.0
```

The manifest is added in a commit after the Dockerfile commit it names. The workflow verifies that the named commit is an ancestor of the manifest revision, and takes the Dockerfile from that exact commit. The repository's Dockerfile is intentionally parameterized; the manifest is the source of the upstream digest and output tag.

`platforms` is an optional non-empty YAML list of distinct `linux/amd64` and/or `linux/arm64` values. Omit it for the original AMD64-only build. To build both platforms from scratch, list both and omit `reuse-amd64`.

## Publishing

- Adding one or more new manifests to `main` builds and publishes each added manifest independently.
- Editing an existing manifest does not trigger an automatic build. Use **Actions → Build Hermes image → Run workflow** and enter its path (for example, `manifests/v1.1.0.yaml`) to deliberately build the edited inputs.
- A build may replace an existing version tag. The workflow summary records the resulting registry digest; use that digest when pinning a deployment.
- Publishing never deploys the image or changes Portainer.

The package is intended to be public at `ghcr.io/heliosquasar/hermes-agent`. GitHub may require its visibility to be changed to public once in the package settings after its first successful publication.

### Adding ARM64 to an existing AMD64 tag

With both platforms selected, `reuse-amd64` can pin an existing AMD64-only index as a bare `sha256:` digest in the same GHCR repository. For `v1.1.1` the pinned index supplies AMD64 child `sha256:a62e062f3cef98d8d9c1ba90e334fd7f5376f24f6ead85debcf4d6d7b0682322`; CI does not rebuild it. CI builds and loads ARM64, checks `--version`, `uname -m`, and the absence of `neutts` in facts, then uses the same builder cache to push ARM64 by digest without moving the version tag. It checks that the pushed ARM64 manifest digest matches the smoke-tested build, dry-runs assembly from both immutable indexes, verifies the two child digests and attestations, then publishes and reads back the combined index.

Reuse only proceeds if the version tag still points to `reuse-amd64`, with a second check immediately before publishing. The check is not an atomic registry lock; avoid changing the tag from outside the workflow during publication. Once the tag has moved, a rerun with the original reuse pin fails closed. If a run fails at or after publication, check the tag before retrying. An unsuccessful run can leave an untagged ARM64 index in GHCR. Editing an existing manifest still requires a deliberate workflow dispatch.

## First setup

1. Commit and push `Dockerfile` to `main`.
2. Put that commit's full SHA in `manifests/v1.1.0.yaml` in place of `REPLACE_WITH_DOCKERFILE_COMMIT`, then commit and push the manifest.
3. Review the Actions run, make the GHCR package public if needed, and verify its digest before considering the artifact for deployment.

GitHub Actions needs the repository's built-in `GITHUB_TOKEN` with `packages: write`. No manually configured registry secret is needed. The workflow has no deploy step.
