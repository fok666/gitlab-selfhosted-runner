#!/bin/bash
set -euo pipefail

# GitLab Runner Stop Script
# Gracefully stops and removes all GitLab runner containers

echo "Stopping GitLab runners..."
echo ""

# Get list of all runner containers (including restarting/exited)
RUNNER_CONTAINERS=$(docker ps -a --filter "name=gitlab-runner-" --format "{{.Names}}" | sort)

if [ -z "$RUNNER_CONTAINERS" ]; then
  echo "No GitLab runner containers found."
  exit 0
fi

CONTAINER_COUNT=$(echo "$RUNNER_CONTAINERS" | wc -l | tr -d ' ')
echo "Found $CONTAINER_COUNT runner container(s)"
echo ""

# Stop each runner gracefully in parallel so multi-runner hosts finish within Spot termination windows
STOP_TIMEOUT="${STOP_TIMEOUT:-90}"
PIDS=()
while IFS= read -r CONTAINER_NAME; do
  [ -z "$CONTAINER_NAME" ] && continue
  echo "Stopping $CONTAINER_NAME..."
  (
    # Try graceful shutdown first (runner will unregister itself via start.sh cleanup)
    docker stop -t "${STOP_TIMEOUT}" "$CONTAINER_NAME" > /dev/null 2>&1 || true

    # Remove the container
    docker rm "$CONTAINER_NAME" > /dev/null 2>&1 || true

    echo "  $CONTAINER_NAME stopped and removed"
  ) &
  PIDS+=("$!")
done <<< "$RUNNER_CONTAINERS"

for PID in "${PIDS[@]}"; do
  wait "$PID" || true
done

echo ""
echo "All GitLab runners stopped successfully!"
exit 0
