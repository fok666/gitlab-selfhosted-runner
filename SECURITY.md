# Security Policy

## Reporting a Vulnerability

Do **not** open a public GitHub issue for security vulnerabilities. Report them privately through [GitHub Security Advisories](https://github.com/fok666/gitlab-selfhosted-runner/security/advisories/new) with reproduction steps, affected image profile or script, and potential impact.

## Security Practices

- Published images are scanned with Trivy and built with SPDX SBOMs.
- Pass `GITLAB_TOKEN` and other credentials via environment variables or secret stores at runtime; never bake tokens into Docker images or commit them to Git.
- Prefer the smallest profile (`minimal`, `k8s`, `iac`) that covers your pipeline requirements to reduce attack surface.
- Review host-level Docker socket mounting (`run.sh`) and sudoers configuration in [ARCHITECTURE.md](ARCHITECTURE.md) before deploying on shared infrastructure.
