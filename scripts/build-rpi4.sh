#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
container_running || die "yocto-build container is not running."
TARGET="${1:-core-image-minimal}"
timestamp="$(date +%Y%m%d-%H%M%S)"
log_file="${PROJECT_ROOT}/artifacts/logs/bitbake_rpi4_${TARGET}_${timestamp}.log"
mkdir -p "$(dirname -- "${log_file}")"

set -o pipefail
compose exec -T -e TARGET="${TARGET}" yocto-build bash -lc '
set -eo pipefail
set +u
source /work/poky/oe-init-build-env /work/build-rpi4 >/dev/null
bitbake "$TARGET"
' 2>&1 | tee "${log_file}"
rc="${PIPESTATUS[0]}"
(( rc == 0 )) || exit "${rc}"
log "Raspberry Pi 4 build completed; log=${log_file}"
