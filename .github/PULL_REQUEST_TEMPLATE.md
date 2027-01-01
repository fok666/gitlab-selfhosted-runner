## Summary

<!-- Briefly describe what this PR changes and why. -->

## Related Issue

<!-- Link any related issue, e.g., Fixes #123 -->

## Type of Change

- [ ] Bug fix
- [ ] New feature or tool addition
- [ ] Breaking change
- [ ] Documentation update
- [ ] CI / workflow change

## Affected Areas

- [ ] `Dockerfile` (profiles: `minimal`, `k8s`, `iac`, `iac-pwsh`, `full`)
- [ ] Entrypoint / lifecycle scripts (`start.sh`, `run.sh`, `stop.sh`)
- [ ] Cloud spot/eviction monitors (`ec2_monitor.sh`, `vmss_monitor.sh`)
- [ ] Version check / test scripts (`checkRunnerVersion.sh`, `test-tools.sh`)
- [ ] GitHub Actions workflows (`.github/workflows/`)
- [ ] Documentation (`README.md`, `ARCHITECTURE.md`)

## Verification

- [ ] Built affected profile(s) locally (`docker build --target <profile> .`)
- [ ] Verified `linux/amd64` and `linux/arm64` compatibility (if Dockerfile changed)
- [ ] Ran `test-tools.sh` inside the built container
- [ ] Ran `shellcheck *.sh` (if shell scripts changed)
- [ ] Verified no hardcoded tokens or secrets were committed
- [ ] Updated `README.md` / `ARCHITECTURE.md` if profiles or tools changed
