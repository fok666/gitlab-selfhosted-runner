#!/bin/bash
set -euo pipefail

# Check latest GitLab Runner release version
curl -fsSI "https://gitlab.com/api/v4/projects/250833/releases/permalink/latest" \
  | grep -i "^location:" \
  | grep -Eo "v[0-9]+\.[0-9]+\.[0-9]+" \
  | sed 's/^v//'
