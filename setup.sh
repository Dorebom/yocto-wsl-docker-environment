#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

WITH_META=0
WITH_RPI4=0
SKIP_CLONE=0
SKIP_BUILD=0
SKIP_INIT_BUILD=0
NO_CACHE=0
QEMU_BUILD_PROFILE="qemu-default"

usage() {
  cat <<USAGE
Usage: ./setup.sh [options]

Options:
  --with-meta-openembedded  Clone pinned meta-openembedded and add common layers
  --with-rpi4               Clone pinned meta-openembedded/meta-raspberrypi and initialize build-rpi4
  --all-layers              Same as --with-rpi4
  --skip-clone              Do not clone repositories
  --skip-build              Do not build Docker image
  --skip-init-build         Do not initialize build directories
  --no-cache                Rebuild Docker image without Docker layer cache
  --qemu-profile PROFILE    qemu-default (default) or l2a-systemd
  -h, --help                Show this help

Environment:
  FORCE_ENV_REGENERATE=1    Regenerate managed docker/.env using current VERSION image tags
                             (recommended when upgrading from an older release)
USAGE
}

while (($#)); do
  case "$1" in
    --with-meta-openembedded) WITH_META=1 ;;
    --with-rpi4|--all-layers) WITH_META=1; WITH_RPI4=1 ;;
    --skip-clone) SKIP_CLONE=1 ;;
    --skip-build) SKIP_BUILD=1 ;;
    --skip-init-build) SKIP_INIT_BUILD=1 ;;
    --no-cache) NO_CACHE=1 ;;
    --qemu-profile)
      shift
      (($#)) || { printf 'Missing value for --qemu-profile\n' >&2; exit 64; }
      QEMU_BUILD_PROFILE="$1"
      ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 64 ;;
  esac
  shift
done

# shellcheck disable=SC1091
source "${ROOT}/scripts/lib.sh"
validate_build_profile "${QEMU_BUILD_PROFILE}"
QEMU_BUILD_DIR="$(build_profile_default_dir "${QEMU_BUILD_PROFILE}")"

"${ROOT}/scripts/init-directories.sh"
"${ROOT}/scripts/verify-host.sh" "$([[ "${WITH_RPI4}" == "1" ]] && echo walkthrough || echo qemu)"

if (( SKIP_CLONE == 0 )); then
  "${ROOT}/scripts/clone-poky.sh"
  if (( WITH_META == 1 )); then "${ROOT}/scripts/clone-meta-openembedded.sh"; fi
  if (( WITH_RPI4 == 1 )); then "${ROOT}/scripts/clone-meta-raspberrypi.sh"; fi
fi
"${ROOT}/scripts/verify-repositories.sh"

if (( SKIP_BUILD == 0 )); then
  NO_CACHE="${NO_CACHE}" "${ROOT}/scripts/build-container.sh"
fi

"${ROOT}/scripts/start-container.sh"
"${ROOT}/scripts/verify-container.sh"

if (( SKIP_INIT_BUILD == 0 )); then
  BUILD_PROFILE="${QEMU_BUILD_PROFILE}" BUILD_DIR="${QEMU_BUILD_DIR}" "${ROOT}/scripts/init-build-qemu.sh"
  if (( WITH_RPI4 == 1 )); then "${ROOT}/scripts/init-build-rpi4.sh"; fi
fi
if (( WITH_META == 1 )); then BUILD_DIR="${QEMU_BUILD_DIR}" "${ROOT}/scripts/add-meta-openembedded-layers.sh"; fi

printf '\nVersion / environment fingerprint after setup:\n'
"${ROOT}/scripts/version-fingerprint.sh" || true

cat <<DONE

Setup completed.

Enter normal build container:
  ./scripts/enter-container.sh

QEMU build profile:
  ${QEMU_BUILD_PROFILE} (${QEMU_BUILD_DIR})

Verify QEMU build profile:
  BUILD_PROFILE=${QEMU_BUILD_PROFILE} BUILD_DIR=${QEMU_BUILD_DIR} ./scripts/verify-build-profile.sh

Build qemux86-64:
  BUILD_DIR=${QEMU_BUILD_DIR} ./scripts/build-qemu.sh core-image-minimal
DONE

if (( WITH_RPI4 == 1 )); then
cat <<DONE
Build Raspberry Pi 4:
  ./scripts/build-rpi4.sh core-image-minimal

Prepare isolated walkthrough:
  ./scripts/prepare-walkthrough-run.sh <run-id> <operator-materials-dir>
  ./scripts/build-walkthrough-container.sh
  ./scripts/start-walkthrough-operator.sh
DONE
fi
