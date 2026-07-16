#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
walkthrough_container_running || die "Walkthrough operator container is not running."

compose --profile walkthrough exec -T yocto-walkthrough-operator bash -lc '
set -euo pipefail
[[ "$(whoami)" == "yocto" ]]
[[ "$(id -u)" != "0" ]]
if sudo -n true >/dev/null 2>&1; then
  echo "sudo unexpectedly available" >&2
  exit 1
fi
grep -q "NoNewPrivs:[[:space:]]*1" /proc/1/status
test -d /operator/materials
test -r /operator/materials
test -d /work/poky
test -d /work/meta-openembedded
test -d /work/meta-raspberrypi
test -d /evidence
test -w /work
test -w /evidence
test -w /cache/downloads
test -w /cache/sstate-cache
test ! -e /work/agent
test ! -e /work/verification
test ! -e /work/walkthrough
test ! -e /artifacts
test ! -w /work/poky
test ! -w /work/meta-openembedded
test ! -w /work/meta-raspberrypi
printf "walkthrough operator isolation verification: PASS\n"
'
