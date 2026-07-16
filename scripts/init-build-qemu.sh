#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
container_running || die "yocto-build container is not running."

BUILD_DIR="${BUILD_DIR:-/work/build-qemu}"
MACHINE="${MACHINE:-qemux86-64}"

compose exec -T \
  -e BUILD_DIR="${BUILD_DIR}" \
  -e MACHINE="${MACHINE}" \
  yocto-build bash -lc '
set -eo pipefail
test -f /work/poky/oe-init-build-env
test -f /opt/yocto-env/config/local.conf.managed
set +u
source /work/poky/oe-init-build-env "$BUILD_DIR" >/dev/null

python3 - <<"PYCODE"
from pathlib import Path
import os
import re

path = Path(os.environ["BUILD_DIR"]) / "conf/local.conf"
template_path = Path("/opt/yocto-env/config/local.conf.managed")
machine = os.environ["MACHINE"]

text = path.read_text(encoding="utf-8")
template = template_path.read_text(encoding="utf-8").strip()
template, count = re.subn(
    r"^MACHINE\s+\?\?=.*$",
    f"MACHINE ??= \"{machine}\"",
    template,
    count=1,
    flags=re.MULTILINE,
)
if count != 1:
    raise SystemExit(f"MACHINE setting not found in {template_path}")

# Remove both the legacy unversioned block and versioned qemux86-64 blocks.
out = []
skipping = False
for line in text.splitlines():
    is_begin = (
        line == "# BEGIN yocto-docker-env managed block"
        or (
            line.startswith("# BEGIN yocto-docker-env ")
            and "qemux86-64 managed block" in line
        )
    )
    is_end = (
        line == "# END yocto-docker-env managed block"
        or (
            line.startswith("# END yocto-docker-env ")
            and "qemux86-64 managed block" in line
        )
    )
    if is_begin:
        skipping = True
        continue
    if skipping and is_end:
        skipping = False
        continue
    if not skipping:
        out.append(line)
if skipping:
    raise SystemExit("Unclosed yocto-docker-env qemux86-64 managed block in local.conf")

base = "\n".join(out).rstrip()
path.write_text(base + "\n\n" + template + "\n", encoding="utf-8")
rendered = path.read_text(encoding="utf-8")
assert f"MACHINE ??= \"{machine}\"" in rendered
assert "DL_DIR ?= \"/cache/downloads\"" in rendered
assert "SSTATE_DIR ?= \"/cache/sstate-cache\"" in rendered
PYCODE

printf "Initialized build directory: %s\n" "$BUILD_DIR"
printf "MACHINE=%s\n" "$MACHINE"
bitbake -e 2>/dev/null | grep -E "^(DL_DIR|SSTATE_DIR|MACHINE)=" | head -3
'
