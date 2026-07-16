#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

for cmd in bash python3 find sha256sum; do
  require_command "${cmd}"
done
python3 -c 'import yaml' >/dev/null 2>&1 || \
  die "Python module 'yaml' is required. Install it with: sudo apt install python3-yaml"

failed=0
while IFS= read -r -d '' file; do
  bash -n "$file" || failed=1
done < <(find "${PROJECT_ROOT}" -type f -name '*.sh' -print0)

python3 "${PROJECT_ROOT}/tests/test_layout.py"

python3 - "${PROJECT_ROOT}/docker/compose.yaml" <<'PYCODE'
from pathlib import Path
import sys, yaml
data = yaml.safe_load(Path(sys.argv[1]).read_text(encoding="utf-8"))
assert {"yocto-build", "yocto-walkthrough-operator"} <= set(data["services"])
print("Compose YAML parse: PASS")
PYCODE

if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  temporary_env=0
  if [[ ! -f "${DOCKER_DIR}/.env" ]]; then
    cp "${DOCKER_DIR}/.env.example" "${DOCKER_DIR}/.env"
    temporary_env=1
  fi
  (cd "${DOCKER_DIR}" && docker compose --env-file .env config >/dev/null)
  (cd "${DOCKER_DIR}" && docker compose --env-file .env --profile walkthrough config >/dev/null)
  if [[ "${temporary_env}" == "1" ]]; then rm -f "${DOCKER_DIR}/.env"; fi
  log "Docker Compose config: PASS"
else
  warn "Docker Compose runtime validation skipped: Docker unavailable."
fi

if [[ -f "${PROJECT_ROOT}/MANIFEST.sha256" ]]; then
  (cd "${PROJECT_ROOT}" && sha256sum -c MANIFEST.sha256 >/dev/null)
  log "Package manifest: PASS"
fi

(( failed == 0 )) || exit 1
log "Package validation: PASS"
