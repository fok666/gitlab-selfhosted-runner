#!/bin/bash
set -euo pipefail

# Azure VMSS Scheduled Events Monitor
# Monitors Azure VM Scale Set scheduled events for termination signals
# Reference: https://learn.microsoft.com/en-us/azure/virtual-machines/linux/scheduled-events

METADATA_ENDPOINT='http://169.254.169.254/metadata/scheduledevents?api-version=2020-07-01'
STOP_SCRIPT="${STOP_SCRIPT:-/opt/stop.sh}"
LOCK_FILE="${LOCK_FILE:-/var/lock/vmss-monitor.lock}"

if command -v flock >/dev/null 2>&1; then
  exec 9>"${LOCK_FILE}"
  if ! flock -n 9; then
    echo "Another vmss_monitor.sh instance is already running; skipping."
    exit 0
  fi
fi

echo "Checking for VMSS scheduled events..."

# Query Azure Instance Metadata Service for scheduled events
EVENTS_JSON=$(curl -sf --connect-timeout 5 --max-time 10 "$METADATA_ENDPOINT" -H 'Metadata: true')

# Extract all Terminate and Preempt (Spot eviction) event IDs using jq
EVENT_IDS=$(jq -r '.Events[]? | select(.EventType == "Terminate" or .EventType == "Preempt") | .EventId' <<< "$EVENTS_JSON")

# Check if any termination event is scheduled
if [ -n "$EVENT_IDS" ]; then
  echo "Terminate event detected! Initiating graceful shutdown..."

  # Start agent shutdown, if script exists and is executable
  if [ -x "$STOP_SCRIPT" ]; then
    echo "Executing stop script: $STOP_SCRIPT"
    "$STOP_SCRIPT"
  else
    echo "Warning: Stop script not found or not executable: $STOP_SCRIPT"
  fi

  # Acknowledge each Terminate event to Azure
  while IFS= read -r EventId; do
    [ -z "$EventId" ] && continue
    echo "Acknowledging event: $EventId"
    JSON_PAYLOAD=$(jq -n --arg eventId "$EventId" '{"StartRequests": [{"EventId": $eventId}]}')
    curl -sf --connect-timeout 5 --max-time 10 -X POST "$METADATA_ENDPOINT" \
      -H 'Metadata: true' \
      -H 'Content-Type: application/json' \
      -d "$JSON_PAYLOAD"
    echo "Event acknowledged successfully"
  done <<< "$EVENT_IDS"
else
  echo "No termination events scheduled"
fi

exit 0
