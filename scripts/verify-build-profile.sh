#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
container_running || die "yocto-build container is not running."

BUILD_PROFILE="${BUILD_PROFILE:-qemu-default}"
validate_build_profile "${BUILD_PROFILE}"
BUILD_DIR="${BUILD_DIR:-$(build_profile_default_dir "${BUILD_PROFILE}")}"
MACHINE="${MACHINE:-qemux86-64}"

compose exec -T \
  -e BUILD_DIR="${BUILD_DIR}" \
  -e BUILD_PROFILE="${BUILD_PROFILE}" \
  -e MACHINE="${MACHINE}" \
  yocto-build bash -lc '
set -eo pipefail
test -f /work/poky/oe-init-build-env
test -f "$BUILD_DIR/conf/local.conf"
test -f /opt/yocto-env/scripts/verify-build-profile.py
set +u
source /work/poky/oe-init-build-env "$BUILD_DIR" >/dev/null
python3 /opt/yocto-env/scripts/verify-build-profile.py \
  --profile "$BUILD_PROFILE" \
  --local-conf "$BUILD_DIR/conf/local.conf" \
  --machine "$MACHINE"
'
