#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
require_command git
load_repository_lock
DEST="${PROJECT_ROOT}/workspace/meta-openembedded"

if [[ ! -d "${DEST}/.git" ]]; then
  log "Cloning meta-openembedded ${META_OPENEMBEDDED_BRANCH} at locked revision ${META_OPENEMBEDDED_REVISION}"
  git clone --branch "${META_OPENEMBEDDED_BRANCH}" --single-branch \
    "${META_OPENEMBEDDED_REPOSITORY}" "${DEST}"
else
  log "Using existing meta-openembedded repository: ${DEST}"
fi

git -C "${DEST}" fetch origin "${META_OPENEMBEDDED_BRANCH}"
git -C "${DEST}" cat-file -e "${META_OPENEMBEDDED_REVISION}^{commit}" 2>/dev/null || \
  git -C "${DEST}" fetch origin "${META_OPENEMBEDDED_REVISION}"
git -C "${DEST}" checkout --detach "${META_OPENEMBEDDED_REVISION}"
git_repository_state "meta-openembedded" "${DEST}" "${META_OPENEMBEDDED_REVISION}"
