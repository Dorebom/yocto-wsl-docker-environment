#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
compose ps
compose --profile walkthrough ps 2>/dev/null || true
printf '\nRepository state:\n'
"${SCRIPT_DIR}/verify-repositories.sh" 2>&1 || true
printf '\nHost storage:\n'
du -sh \
  "${PROJECT_ROOT}/workspace" \
  "${PROJECT_ROOT}/cache/downloads" \
  "${PROJECT_ROOT}/cache/sstate-cache" \
  "${PROJECT_ROOT}/artifacts" \
  "${PROJECT_ROOT}/walkthrough" 2>/dev/null || true
