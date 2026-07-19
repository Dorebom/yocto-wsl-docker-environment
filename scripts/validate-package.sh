#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

for cmd in bash find sha256sum; do
  require_command "${cmd}"
done

HOST_PYTHON="$(resolve_host_python)"
verify_host_python 1

# Validate only repository-owned shell sources. Runtime/build trees under
# workspace/, cache/, artifacts/, and walkthrough/runs/ may contain upstream
# files named *.sh that are not Bash scripts and must never be linted here.
failed=0
repository_shell_roots=(
  "${PROJECT_ROOT}/setup.sh"
)

for file in "${repository_shell_roots[@]}"; do
  bash -n "$file" || failed=1
done

while IFS= read -r -d '' file; do
  bash -n "$file" || failed=1
done < <(find "${PROJECT_ROOT}/scripts" -type f -name '*.sh' -print0)

"${HOST_PYTHON}" "${PROJECT_ROOT}/tests/test_layout.py"

"${HOST_PYTHON}" - "${PROJECT_ROOT}/docker/compose.yaml" <<'PYCODE'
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
