#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
container_running || die "yocto-build container is not running."

BUILD_DIR="${BUILD_DIR:-/work/build-qemu}"
MACHINE="${MACHINE:-qemux86-64}"
TARGET="${1:-core-image-minimal}"
STAMP="$(date +%Y%m%d_%H%M%S)"
LOG_FILE="${PROJECT_ROOT}/artifacts/logs/bitbake_${TARGET//[^A-Za-z0-9_.-]/_}_${STAMP}.log"
mkdir -p "$(dirname -- "${LOG_FILE}")"

log "Building ${TARGET}; build_dir=${BUILD_DIR}; log=${LOG_FILE}"
set -o pipefail
compose exec -T \
  -e BUILD_DIR="${BUILD_DIR}" \
  -e MACHINE="${MACHINE}" \
  -e TARGET="${TARGET}" \
  yocto-build bash -lc '
set -eo pipefail
set +u
source /work/poky/oe-init-build-env "$BUILD_DIR" >/dev/null
python3 /opt/yocto-env/scripts/verify-build-profile.py \
  --profile auto \
  --local-conf "$BUILD_DIR/conf/local.conf" \
  --machine "$MACHINE"
exec bitbake "$TARGET"
' 2>&1 | tee "${LOG_FILE}"
