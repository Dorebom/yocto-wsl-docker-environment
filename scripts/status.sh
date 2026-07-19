#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
printf 'Version / environment fingerprint:\n'
"${SCRIPT_DIR}/version-fingerprint.sh" 2>&1 || true
printf '\nService state:\n'
compose ps
compose --profile walkthrough ps 2>/dev/null || true
printf '\nRepository state:\n'
"${SCRIPT_DIR}/verify-repositories.sh" 2>&1 || true
printf '\nEvidence state:\n'
if [[ -f "${PROJECT_ROOT}/artifacts/evidence/.latest-run" ]]; then
  latest_run="$(<"${PROJECT_ROOT}/artifacts/evidence/.latest-run")"
  printf 'latest_run=%s\n' "${latest_run}"
  printf 'latest_path=%s\n' "${PROJECT_ROOT}/artifacts/evidence/${latest_run}"
else
  printf 'latest_run=none\n'
fi
printf '\nHost storage:\n'
du -sh \
  "${PROJECT_ROOT}/workspace" \
  "${PROJECT_ROOT}/cache/downloads" \
  "${PROJECT_ROOT}/cache/sstate-cache" \
  "${PROJECT_ROOT}/artifacts" \
  "${PROJECT_ROOT}/walkthrough" 2>/dev/null || true
