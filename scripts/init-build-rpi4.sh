#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
container_running || die "yocto-build container is not running."
for repo in poky meta-openembedded meta-raspberrypi; do
  [[ -d "${PROJECT_ROOT}/workspace/${repo}" ]] || die "Required repository missing: workspace/${repo}"
done

compose exec -T yocto-build bash -lc '
set -eo pipefail
set +u
BUILD_DIR=/work/build-rpi4
source /work/poky/oe-init-build-env "$BUILD_DIR" >/dev/null

python3 - <<"PYCODE"
from pathlib import Path
path = Path("conf/local.conf")
text = path.read_text(encoding="utf-8")
block_path = Path("/opt/yocto-env/config/local.conf.rpi4.managed")
block = block_path.read_text(encoding="utf-8").strip()

out = []
skipping = False
for line in text.splitlines():
    is_begin = line.startswith("# BEGIN yocto-docker-env ") and "Raspberry Pi 4 managed block" in line
    is_end = line.startswith("# END yocto-docker-env ") and "Raspberry Pi 4 managed block" in line
    if is_begin:
        skipping = True
        continue
    if skipping and is_end:
        skipping = False
        continue
    if not skipping:
        out.append(line)
if skipping:
    raise SystemExit("Unclosed yocto-docker-env Raspberry Pi 4 managed block in local.conf")

base = "\n".join(out).rstrip()
path.write_text(base + "\n\n" + block + "\n", encoding="utf-8")
assert "MACHINE = \"raspberrypi4-64\"" in path.read_text(encoding="utf-8")
PYCODE

for layer in \
  /work/meta-openembedded/meta-oe \
  /work/meta-openembedded/meta-python \
  /work/meta-openembedded/meta-networking \
  /work/meta-raspberrypi
do
  bitbake-layers show-layers | awk "{print \$2}" | grep -Fxq "$layer" || \
    bitbake-layers add-layer "$layer"
done

bitbake-layers show-layers
bitbake-layers show-recipes core-image-minimal >/dev/null
bitbake -e core-image-minimal | grep -E "^(MACHINE|DL_DIR|SSTATE_DIR|IMAGE_FSTYPES)="
'
log "Raspberry Pi 4 build directory initialized: workspace/build-rpi4"
