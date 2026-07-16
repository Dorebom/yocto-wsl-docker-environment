#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
require_command git
load_repository_lock
DEST="${PROJECT_ROOT}/workspace/meta-raspberrypi"

if [[ ! -d "${DEST}/.git" ]]; then
  log "Cloning meta-raspberrypi ${META_RASPBERRYPI_BRANCH} at locked revision ${META_RASPBERRYPI_REVISION}"
  git clone --branch "${META_RASPBERRYPI_BRANCH}" --single-branch \
    "${META_RASPBERRYPI_REPOSITORY}" "${DEST}"
else
  log "Using existing meta-raspberrypi repository: ${DEST}"
fi

git -C "${DEST}" fetch origin "${META_RASPBERRYPI_BRANCH}"
git -C "${DEST}" cat-file -e "${META_RASPBERRYPI_REVISION}^{commit}" 2>/dev/null || \
  git -C "${DEST}" fetch origin "${META_RASPBERRYPI_REVISION}"
git -C "${DEST}" checkout --detach "${META_RASPBERRYPI_REVISION}"
git_repository_state "meta-raspberrypi" "${DEST}" "${META_RASPBERRYPI_REVISION}"
