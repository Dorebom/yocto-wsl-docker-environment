#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
DEST="${1:-${PROJECT_ROOT}/workspace/yocto_level1_canonical_dual_use}"
[[ -d "${DEST}/agent/src" ]] || die "Agent project not found at ${DEST}"
container_running || die "yocto-build container is not running."
REL="${DEST#${PROJECT_ROOT}/workspace/}"
[[ "${REL}" != "${DEST}" ]] || die "Agent project must be under workspace/"

BEFORE="$(mktemp)"
AFTER="$(mktemp)"
trap 'rm -f "${BEFORE}" "${AFTER}"' EXIT

find "${DEST}/agent/src" "${DEST}/agent/tests" -type f \
  \( -name '*.py' -o -name '*.yaml' -o -name '*.json' \) \
  -print0 | sort -z | xargs -0 sha256sum > "${BEFORE}"

compose exec -T -e PROJECT="/work/${REL}" yocto-build bash -lc '
set -euo pipefail
cd "$PROJECT"
export PYTHONPATH=. PYTHONDONTWRITEBYTECODE=1
python3 - <<"PYCODE"
from pathlib import Path
import ast
for path in [Path("agent/src/yocto_shell.py"), Path("agent/src/layer_inspector.py")]:
    ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
shell_text = Path("agent/src/yocto_shell.py").read_text(encoding="utf-8")
assert "set +u" in shell_text
layer_text = Path("agent/src/layer_inspector.py").read_text(encoding="utf-8")
assert "show-machines" in layer_text
assert "discover" in layer_text.lower() or "fallback" in layer_text.lower()
PYCODE
python3 -m pytest -q \
  -p no:cacheprovider \
  agent/tests/test_yocto_shell.py \
  agent/tests/test_layer_inspector.py
'

find "${DEST}/agent/src" "${DEST}/agent/tests" -type f \
  \( -name '*.py' -o -name '*.yaml' -o -name '*.json' \) \
  -print0 | sort -z | xargs -0 sha256sum > "${AFTER}"
cmp -s "${BEFORE}" "${AFTER}" || die "Agent source changed during read-only verification."
log "Agent read-only compatibility verification: PASS"
