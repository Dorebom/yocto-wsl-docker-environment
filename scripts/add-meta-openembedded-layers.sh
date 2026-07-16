#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
container_running || die "yocto-build container is not running."

BUILD_DIR="${BUILD_DIR:-/work/build-qemu}"
compose exec -T -e BUILD_DIR="${BUILD_DIR}" yocto-build bash -lc '
set -eo pipefail
test -d /work/meta-openembedded/meta-oe
test -d /work/meta-openembedded/meta-python
test -d /work/meta-openembedded/meta-networking
set +u
source /work/poky/oe-init-build-env "$BUILD_DIR" >/dev/null
for layer in \
  /work/meta-openembedded/meta-oe \
  /work/meta-openembedded/meta-python \
  /work/meta-openembedded/meta-networking
do
  if bitbake-layers show-layers | grep -Fq "$layer"; then
    printf "already-added: %s\n" "$layer"
  else
    bitbake-layers add-layer "$layer"
  fi
done
bitbake-layers show-layers
'
