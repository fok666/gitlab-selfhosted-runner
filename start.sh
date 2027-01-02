#!/bin/bash
set -euo pipefail

if [ -z "${GITLAB_URL:-}" ]; then
  echo 1>&2 "error: missing GITLAB_URL environment variable"
  exit 1
fi

TOKEN_CREATED=0
if [ -z "${GITLAB_TOKEN_FILE:-}" ]; then
  if [ -z "${GITLAB_TOKEN:-}" ]; then
    echo 1>&2 "error: missing GITLAB_TOKEN environment variable"
    exit 1
  fi

  GITLAB_TOKEN_FILE=/tmp/.gitlab-runner-token
  (
    umask 077
    printf '%s' "$GITLAB_TOKEN" > "$GITLAB_TOKEN_FILE"
  )
  TOKEN_CREATED=1
fi

unset GITLAB_TOKEN

print_header() {
  lightcyan='\033[1;36m'
  nocolor='\033[0m'
  echo -e "${lightcyan}$1${nocolor}"
}

CLEANED_UP=0
RUNNER_PID=""

cleanup() {
  if [ "$CLEANED_UP" -eq 1 ]; then
    return
  fi
  CLEANED_UP=1

  print_header "Cleanup. Stopping and unregistering GitLab Runner..."

  if [ -n "$RUNNER_PID" ] && kill -0 "$RUNNER_PID" 2>/dev/null; then
    kill -QUIT "$RUNNER_PID" 2>/dev/null || true
    wait "$RUNNER_PID" 2>/dev/null || true
  fi

  gitlab-runner unregister --all-runners || true

  if [ "$TOKEN_CREATED" -eq 1 ]; then
    rm -f "$GITLAB_TOKEN_FILE"
  fi
}

print_header "1. Registering GitLab Runner..."

TOKEN_VALUE="$(cat "$GITLAB_TOKEN_FILE")"
REGISTER_ARGS=(
  --non-interactive
  --url "$GITLAB_URL"
  --token "$TOKEN_VALUE"
  --executor "${RUNNER_EXECUTOR:-docker}"
  --docker-image "${RUNNER_DOCKER_IMAGE:-alpine:latest}"
  --description "${RUNNER_NAME:-$(hostname)}"
)

# Modern runner authentication tokens (glrt-*) configure tags/locking server-side in GitLab;
# only pass legacy registration flags for non-glrt tokens.
if [[ "$TOKEN_VALUE" != glrt-* ]]; then
  REGISTER_ARGS+=(
    --tag-list "${RUNNER_TAGS:-docker,linux}"
    --run-untagged="${RUNNER_RUN_UNTAGGED:-false}"
    --locked="${RUNNER_LOCKED:-false}"
    --access-level="${RUNNER_ACCESS_LEVEL:-not_protected}"
  )
fi

unset TOKEN_VALUE

gitlab-runner register "${REGISTER_ARGS[@]}"

if [ "$TOKEN_CREATED" -eq 1 ]; then
  rm -f "$GITLAB_TOKEN_FILE"
  TOKEN_CREATED=0
fi

print_header "2. Running GitLab Runner..."

on_exit() {
  local rc=$?
  cleanup
  exit "$rc"
}

trap on_exit EXIT
trap 'cleanup; exit 130' INT
trap 'cleanup; exit 143' TERM

# Run the runner in background so PID 1 bash can receive and handle SIGTERM/SIGINT
gitlab-runner run --working-directory=/runner &
RUNNER_PID=$!
wait "$RUNNER_PID"
