#!/usr/bin/env bash
# Unified, token-efficient local lint gate for Docker runner repositories.
# Usage:
#   ./scripts/lint.sh              # run all checks
#   ./scripts/lint.sh --changed    # run only checks relevant to changed files

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

MODE="all"
for arg in "$@"; do
  case "$arg" in
    --changed) MODE="changed" ;;
    --all) MODE="all" ;;
    -h|--help)
      sed -n '2,6p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 2
      ;;
  esac
done

FAILURES=0
SKIPPED=0

run_check() {
  local name="$1"
  shift
  local out
  if out=$("$@" 2>&1); then
    printf '[PASS] %s\n' "$name"
  else
    printf '[FAIL] %s\n' "$name"
    printf '%s\n' "$out" | head -n 60
    FAILURES=$((FAILURES + 1))
  fi
}

skip_check() {
  local name="$1"
  local reason="$2"
  printf '[SKIP] %s (%s)\n' "$name" "$reason"
  SKIPPED=$((SKIPPED + 1))
}

has_changed() {
  local pattern="$1"
  if [ "$MODE" = "all" ]; then
    return 0
  fi
  grep -Eq "$pattern" <<< "$CHANGED_FILES"
}

CHANGED_FILES=""
if [ "$MODE" = "changed" ]; then
  BASE_REF=""
  if git rev-parse --verify origin/main >/dev/null 2>&1; then
    BASE_REF="origin/main"
  elif git rev-parse --verify main >/dev/null 2>&1; then
    BASE_REF="main"
  fi
  CHANGED_FILES=$(
    {
      if [ -n "$BASE_REF" ]; then
        git diff --name-only "$BASE_REF"...HEAD 2>/dev/null || true
      fi
      git diff --name-only 2>/dev/null || true
      git diff --name-only --cached 2>/dev/null || true
      git ls-files --others --exclude-standard 2>/dev/null || true
    } | sort -u
  )
  if [ -z "$CHANGED_FILES" ]; then
    echo "No changed files detected; running all checks."
    MODE="all"
  fi
fi

# 1. Dockerfile linting
if has_changed '^(Dockerfile|\.hadolint\.yaml)$'; then
  if command -v hadolint >/dev/null 2>&1; then
    run_check "hadolint" hadolint Dockerfile
  else
    skip_check "hadolint" "not installed"
  fi
fi

# 2. Shell script linting
if has_changed '\.sh$|^\.shellcheckrc$'; then
  if command -v shellcheck >/dev/null 2>&1; then
    SH_FILES=()
    while IFS= read -r f; do
      SH_FILES+=("$f")
    done < <(find . -path './.git' -prune -o -type f -name '*.sh' -print | sort)
    if [ "${#SH_FILES[@]}" -gt 0 ]; then
      run_check "shellcheck" shellcheck -f gcc -S warning -x "${SH_FILES[@]}"
    fi
  else
    skip_check "shellcheck" "not installed"
  fi
fi

# 3. GitHub Actions workflow linting
if has_changed '^\.github/workflows/'; then
  if command -v actionlint >/dev/null 2>&1; then
    run_check "actionlint" actionlint -no-color -oneline \
      -ignore 'shellcheck reported issue in this script: SC[0-9]+:(info|style):'
  else
    skip_check "actionlint" "not installed"
  fi
fi

# 4. Workflow YAML linting
if has_changed '^\.github/workflows/|^\.yamllint$'; then
  if command -v yamllint >/dev/null 2>&1; then
    run_check "yamllint" yamllint -f parsable -c .yamllint .github/workflows
  else
    skip_check "yamllint" "not installed"
  fi
fi

printf '\nSummary: %d failed, %d skipped\n' "$FAILURES" "$SKIPPED"
exit "$FAILURES"
