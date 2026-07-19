#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

PROFILE="${1:-walkthrough}"
case "${PROFILE}" in
  qemu|walkthrough) ;;
  *) die "Usage: verify-host.sh [qemu|walkthrough]" ;;
esac

for cmd in docker git realpath lsblk ip getent; do require_command "${cmd}"; done
verify_host_python 1
if command -v lsusb >/dev/null 2>&1; then
  log "lsusb is available"
else
  warn "lsusb is not installed. Install usbutils before physical-device preflight."
fi

ensure_wsl_linux_filesystem
log "Project root: ${PROJECT_ROOT}"
if grep -qi microsoft /proc/version 2>/dev/null; then
  log "WSL environment detected"
else
  warn "WSL marker not detected; native Linux is supported for development, but this package targets WSL2."
fi

disk_required=90
memory_required=8
if [[ "${PROFILE}" == "walkthrough" ]]; then
  disk_required=150
  memory_required=16
fi

df -hT "${PROJECT_ROOT}"
available_kib="$(df -Pk "${PROJECT_ROOT}" | awk 'NR==2 {print $4}')"
available_gib=$(( available_kib / 1024 / 1024 ))
if (( available_gib < disk_required )); then
  warn "Free disk is ${available_gib} GiB; ${PROFILE} baseline is ${disk_required} GiB."
else
  log "Free disk: ${available_gib} GiB (baseline ${disk_required} GiB)"
fi

mem_kib="$(awk '/MemTotal/ {print $2}' /proc/meminfo)"
mem_gib=$(( mem_kib / 1024 / 1024 ))
if (( mem_gib < memory_required )); then
  warn "Memory is ${mem_gib} GiB; ${PROFILE} baseline is ${memory_required} GiB."
else
  log "Memory: ${mem_gib} GiB (baseline ${memory_required} GiB)"
fi

docker version >/dev/null
docker compose version
ip route
lsblk -o NAME,TYPE,SIZE,FSTYPE,MOUNTPOINTS,MODEL,SERIAL 2>/dev/null || true
getent hosts github.com >/dev/null || warn "github.com resolution failed"
log "Host verification (${PROFILE}): PASS with any warnings shown above"
