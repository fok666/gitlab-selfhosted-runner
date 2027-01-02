#!/bin/bash
set -euo pipefail

PROFILE="${1:-}"
ARCH="$(uname -m)"

echo "=== Testing GitLab Runner Tools ==="
echo "Architecture: ${ARCH}"
if [ -n "${PROFILE}" ]; then
  echo "Profile: ${PROFILE}"
fi
echo ""

test_tool() {
  local name="$1"
  shift
  echo "Testing ${name}..."
  "$@"
  echo "${name}: OK"
  echo ""
}

check_tool() {
  local bin="$1"
  local name="$2"
  local required="$3"
  shift 3

  if command -v "${bin}" &> /dev/null; then
    test_tool "${name}" "$@"
  elif [ "${required}" = "true" ]; then
    echo "ERROR: Required tool '${name}' (${bin}) not found for profile '${PROFILE}'" >&2
    exit 1
  fi
}

# Determine which tool groups are required for the requested profile
REQ_DOCKER=false
REQ_K8S=false
REQ_CLOUD=false
REQ_IAC=false
REQ_PWSH=false
REQ_GLAB=false

case "${PROFILE}" in
  ""|minimal)
    ;;
  k8s)
    REQ_DOCKER=true
    REQ_K8S=true
    ;;
  iac)
    REQ_DOCKER=true
    REQ_CLOUD=true
    REQ_IAC=true
    ;;
  iac-pwsh)
    REQ_DOCKER=true
    REQ_CLOUD=true
    REQ_IAC=true
    REQ_PWSH=true
    ;;
  full)
    REQ_DOCKER=true
    REQ_K8S=true
    REQ_CLOUD=true
    REQ_IAC=true
    REQ_PWSH=true
    REQ_GLAB=true
    ;;
  *)
    echo "ERROR: Unknown profile '${PROFILE}'. Expected one of: minimal, k8s, iac, iac-pwsh, full" >&2
    exit 1
    ;;
esac

# Base tools (always required)
echo "Testing base tools..."
gitlab-runner --version
git --version
curl --version | head -n1
wget --version | head -n1
sudo --version | head -n1 && echo "sudo: OK"
echo "Base tools: OK"
echo ""

# Docker & common tools
check_tool docker "Docker" "${REQ_DOCKER}" docker --version
check_tool jq "jq" "${REQ_DOCKER}" jq --version
check_tool yq "yq" "${REQ_DOCKER}" yq --version

# Kubernetes tools
check_tool kubectl "kubectl" "${REQ_K8S}" kubectl version --client=true --output=yaml
check_tool kubelogin "kubelogin" "${REQ_K8S}" kubelogin --version
check_tool kustomize "Kustomize" "${REQ_K8S}" kustomize version
check_tool helm "Helm" "${REQ_K8S}" helm version

# Cloud CLIs
check_tool az "Azure CLI" "${REQ_CLOUD}" az version --output tsv
check_tool aws "AWS CLI" "${REQ_CLOUD}" aws --version

# IaC tools
check_tool terraform "Terraform" "${REQ_IAC}" terraform version
check_tool tofu "OpenTofu" "${REQ_IAC}" tofu version
if [ "${ARCH}" = "x86_64" ]; then
  check_tool terraspace "Terraspace" "${REQ_IAC}" terraspace --version
else
  check_tool terraspace "Terraspace" "false" terraspace --version
fi

# PowerShell
check_tool pwsh "PowerShell" "${REQ_PWSH}" pwsh -Version

# GitLab CLI
check_tool glab "GitLab CLI" "${REQ_GLAB}" glab --version

echo "=== All available tools tested successfully ==="
