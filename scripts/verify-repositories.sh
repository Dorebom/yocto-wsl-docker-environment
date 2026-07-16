#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
load_repository_lock
git_repository_state "poky" "${PROJECT_ROOT}/workspace/poky" "${POKY_REVISION}"
if [[ -e "${PROJECT_ROOT}/workspace/meta-openembedded" ]]; then
  git_repository_state "meta-openembedded" \
    "${PROJECT_ROOT}/workspace/meta-openembedded" "${META_OPENEMBEDDED_REVISION}"
fi
if [[ -e "${PROJECT_ROOT}/workspace/meta-raspberrypi" ]]; then
  git_repository_state "meta-raspberrypi" \
    "${PROJECT_ROOT}/workspace/meta-raspberrypi" "${META_RASPBERRYPI_REVISION}"
fi
log "Repository lock verification: PASS"
