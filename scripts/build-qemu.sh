#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
container_running || die "yocto-build container is not running."

BUILD_DIR="${BUILD_DIR:-/work/build-qemu}"
TARGET="${1:-core-image-minimal}"
STAMP="$(date +%Y%m%d_%H%M%S)"
LOG_FILE="${PROJECT_ROOT}/artifacts/logs/bitbake_${TARGET//[^A-Za-z0-9_.-]/_}_${STAMP}.log"
mkdir -p "$(dirname -- "${LOG_FILE}")"

log "Building ${TARGET}; log=${LOG_FILE}"
set -o pipefail
compose exec -T \
  -e BUILD_DIR="${BUILD_DIR}" \
  -e TARGET="${TARGET}" \
  yocto-build bash -lc '
set -eo pipefail
set +u
source /work/poky/oe-init-build-env "$BUILD_DIR" >/dev/null
exec bitbake "$TARGET"
' 2>&1 | tee "${LOG_FILE}"
