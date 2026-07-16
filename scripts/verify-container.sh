#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
container_running || die "yocto-build container is not running."

compose exec -T yocto-build bash -lc '
set -euo pipefail
[[ "$(whoami)" == "yocto" ]]
[[ "$(id -u)" != "0" ]]
locale | grep -q "en_US.UTF-8"
for p in /work /work/evidence /cache/downloads /cache/sstate-cache /artifacts; do
  test -d "$p"
  test -w "$p"
  printf "mount-ok: %s\n" "$p"
done
test -L /cache/sstate
for cmd in python3 git gcc make tar ip lsblk getent bzip2; do command -v "$cmd" >/dev/null; done
sudo -n true
printf "container verification: PASS\n"
'
