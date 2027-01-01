# Contributing to `gitlab-selfhosted-runner`

Thanks for your interest in contributing. This guide covers repository scope, local build and test commands, and pull request expectations.

## Repository Scope & Ecosystem

This repository builds and tests multi-architecture Docker images and host/spot management scripts for the GitLab Self-Hosted Runner.

If your change is for Terraform IaC, Kubernetes manifests, or the Interactive Stack Builder, open the issue or pull request in [`fok666/selfhosted-devops`](https://github.com/fok666/selfhosted-devops):

| Repository | Scope |
| --- | --- |
| [`fok666/selfhosted-devops`](https://github.com/fok666/selfhosted-devops) | Terraform IaC (AWS/Azure), Kubernetes manifests, single-host Compose, Stack Builder UI |
| [`fok666/github-selfhosted-runner`](https://github.com/fok666/github-selfhosted-runner) | GitHub Actions runner Dockerfiles and host/spot scripts |
| [`fok666/gitlab-selfhosted-runner`](https://github.com/fok666/gitlab-selfhosted-runner) | GitLab Runner Dockerfiles and host/spot scripts |
| [`fok666/azure-devops-agent`](https://github.com/fok666/azure-devops-agent) | Azure DevOps agent Dockerfiles and host/spot scripts |

## Prerequisites

- **Docker** with Buildx (`docker buildx`)
- **ShellCheck** (for linting `*.sh` scripts)
- **Hadolint** (optional, for linting `Dockerfile`)

## Development Workflow

1. Fork the repository and create a branch from `main`:
   ```bash
   git checkout -b feat/short-description
   ```
   Use prefixes like `feat/`, `fix/`, `docs/`, `refactor/`, or `ci/`.

2. Keep these project conventions intact:
   - **Multi-stage cache efficiency**: Place tools in the appropriate stage (`base`, `common`, `docker-tools`, `k8s-tools`, `cloud-tools`, `iac-tools`, `pwsh-tools`, `full-tools`). See [ARCHITECTURE.md](ARCHITECTURE.md).
   - **Multi-architecture parity**: Verify changes work for both `linux/amd64` and `linux/arm64` (re-declare `ARG TARGETARCH` in any stage that uses it).
   - **Zero hardcoded secrets**: Never commit tokens (`GITLAB_TOKEN`), PATs, or credentials. Always pass them via environment variables or secrets managers.
   - **Clean shell scripts**: Follow `set -euo pipefail`, quote variables, and avoid ShellCheck warnings.

3. Build and test locally before opening a PR (see below).

4. Follow [Conventional Commits](https://www.conventionalcommits.org/) for commit messages (e.g., `fix(docker): pin tool checksum`, `fix(scripts): harden signal trap`, `docs: update profile sizes`).

## Local Verification

### Build a Profile Image

```bash
# Build a specific profile (minimal, k8s, iac, iac-pwsh, full)
docker build --target iac -t gitlab-selfhosted-runner:iac .

# Multi-arch build check (without pushing)
docker buildx build --platform linux/amd64,linux/arm64 --target minimal .
```

### Verify Installed Tools Inside the Container

```bash
docker run --rm --entrypoint /bin/bash gitlab-selfhosted-runner:iac -c "PROFILE=iac /test-tools.sh"
```

(Or mount `./test-tools.sh` if it is not copied into the image: `docker run --rm -v "$PWD/test-tools.sh:/tmp/test-tools.sh:ro" --entrypoint /bin/bash gitlab-selfhosted-runner:iac /tmp/test-tools.sh iac`.)

### Lint Shell Scripts & Dockerfile

```bash
shellcheck *.sh
hadolint Dockerfile
```

## Reporting Bugs & Requesting Features

- Use the [Bug Report](https://github.com/fok666/gitlab-selfhosted-runner/issues/new?template=bug_report.yml) or [Feature Request](https://github.com/fok666/gitlab-selfhosted-runner/issues/new?template=feature_request.yml) templates.
- For security vulnerabilities, do **not** open a public issue. Follow [SECURITY.md](SECURITY.md).

## Code of Conduct

All contributors are expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).
