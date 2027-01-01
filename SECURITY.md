# Security Policy

## Reporting a Vulnerability

Do **not** open a public GitHub issue for security vulnerabilities. Report them privately through [GitHub Security Advisories](https://github.com/fok666/gitlab-selfhosted-runner/security/advisories/new) with reproduction steps, affected image profile or script, and potential impact.

## Security Practices

- Published images are scanned with Trivy (vulnerabilities and secrets), built with SPDX SBOMs, and signed with keyless Sigstore Cosign.
- Pass `GITLAB_TOKEN` and other credentials via environment variables or secret stores at runtime; never bake tokens into Docker images or commit them to Git.
- Prefer the smallest profile (`minimal`, `k8s`, `iac`) that covers your pipeline requirements to reduce attack surface.
- Review host-level Docker socket mounting (`run.sh`) and sudoers configuration in [ARCHITECTURE.md](ARCHITECTURE.md) before deploying on shared infrastructure.

## Verifying Image Signatures (Cosign)

Published multi-arch images on GHCR are signed using keyless [Sigstore Cosign](https://docs.sigstore.dev/cosign/overview/) via GitHub Actions OIDC. Verify an image before deploying:

```bash
cosign verify \
  --certificate-identity-regexp '^https://github\.com/fok666/gitlab-selfhosted-runner/\.github/workflows/docker-image\.yml@refs/heads/main$' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  ghcr.io/fok666/gitlab-selfhosted-runner:latest-iac
```

## Building Zero-Sudo Images

By default, the `runner` user is granted passwordless `sudo` (`/etc/sudoers.d/runner`) for backward compatibility with CI/CD pipelines that install packages at runtime. To build a hardened image without passwordless `sudo`, pass `--build-arg ALLOW_SUDO=false`:

```bash
docker build --target iac --build-arg ALLOW_SUDO=false -t gitlab-runner:iac-nosudo .
```
