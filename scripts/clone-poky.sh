#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
require_command git
load_repository_lock
DEST="${PROJECT_ROOT}/workspace/poky"

if [[ ! -d "${DEST}/.git" ]]; then
  log "Cloning Poky ${POKY_BRANCH} at locked revision ${POKY_REVISION}"
  git clone --branch "${POKY_BRANCH}" --single-branch "${POKY_REPOSITORY}" "${DEST}"
else
  log "Using existing Poky repository: ${DEST}"
fi

git -C "${DEST}" fetch origin "${POKY_BRANCH}"
git -C "${DEST}" cat-file -e "${POKY_REVISION}^{commit}" 2>/dev/null || \
  git -C "${DEST}" fetch origin "${POKY_REVISION}"
git -C "${DEST}" checkout --detach "${POKY_REVISION}"
git_repository_state "poky" "${DEST}" "${POKY_REVISION}"
