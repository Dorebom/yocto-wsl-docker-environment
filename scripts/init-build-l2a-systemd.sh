#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
export BUILD_PROFILE="l2a-systemd"
export BUILD_DIR="${BUILD_DIR:-/work/build-l2a-live}"
exec "${SCRIPT_DIR}/init-build-qemu.sh"
