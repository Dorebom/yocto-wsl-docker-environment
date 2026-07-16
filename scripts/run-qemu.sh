#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
container_running || die "yocto-build container is not running."
BUILD_DIR="${BUILD_DIR:-/work/build-qemu}"
MACHINE="${MACHINE:-qemux86-64}"
IMAGE="${IMAGE:-core-image-minimal}"

compose exec \
  -e BUILD_DIR="${BUILD_DIR}" \
  -e MACHINE="${MACHINE}" \
  -e IMAGE="${IMAGE}" \
  yocto-build bash -lc '
set -eo pipefail
set +u
source /work/poky/oe-init-build-env "$BUILD_DIR" >/dev/null
exec runqemu "$MACHINE" "$IMAGE" nographic slirp
'
