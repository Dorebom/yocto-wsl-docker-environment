#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
container_running || die "yocto-build container is not running."

BUILD_PROFILE="${BUILD_PROFILE:-qemu-default}"
validate_build_profile "${BUILD_PROFILE}"
BUILD_DIR="${BUILD_DIR:-$(build_profile_default_dir "${BUILD_PROFILE}")}"
PROFILE_TEMPLATE="$(build_profile_template "${BUILD_PROFILE}")"
MACHINE="${MACHINE:-qemux86-64}"

compose exec -T \
  -e BUILD_DIR="${BUILD_DIR}" \
  -e BUILD_PROFILE="${BUILD_PROFILE}" \
  -e PROFILE_TEMPLATE="${PROFILE_TEMPLATE}" \
  -e MACHINE="${MACHINE}" \
  yocto-build bash -lc '
set -eo pipefail
test -f /work/poky/oe-init-build-env
test -f "$PROFILE_TEMPLATE"
test -f /opt/yocto-env/scripts/render-build-profile.py
test -f /opt/yocto-env/scripts/verify-build-profile.py
set +u
source /work/poky/oe-init-build-env "$BUILD_DIR" >/dev/null

python3 /opt/yocto-env/scripts/render-build-profile.py \
  --local-conf "$BUILD_DIR/conf/local.conf" \
  --template "$PROFILE_TEMPLATE" \
  --machine "$MACHINE" \
  --profile "$BUILD_PROFILE"

printf "Initialized build directory: %s\n" "$BUILD_DIR"
printf "BUILD_PROFILE=%s\n" "$BUILD_PROFILE"
python3 /opt/yocto-env/scripts/verify-build-profile.py \
  --profile "$BUILD_PROFILE" \
  --local-conf "$BUILD_DIR/conf/local.conf" \
  --machine "$MACHINE"
'
