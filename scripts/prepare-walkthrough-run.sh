#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
HOST_PYTHON="$(resolve_host_python)"

RUN_ID="${1:-}"
MATERIALS_SOURCE="${2:-}"
[[ -n "${RUN_ID}" && -n "${MATERIALS_SOURCE}" ]] || \
  die "Usage: prepare-walkthrough-run.sh <human-walkthrough-YYYYMMDD-HHMMSS> <operator-materials-dir>"
validate_run_id "${RUN_ID}"
[[ -d "${MATERIALS_SOURCE}" ]] || die "Operator materials directory not found: ${MATERIALS_SOURCE}"
for repo in poky meta-openembedded meta-raspberrypi; do
  [[ -d "${PROJECT_ROOT}/workspace/${repo}/.git" ]] || die "Repository not ready: workspace/${repo}"
done

RUN_ROOT="${PROJECT_ROOT}/walkthrough/runs/${RUN_ID}"
[[ ! -e "${RUN_ROOT}" ]] || die "Run ID already exists and cannot be reused: ${RUN_ID}"
mkdir -p \
  "${RUN_ROOT}/workspace/build-qemu/conf" \
  "${RUN_ROOT}/workspace/build-rpi4/conf" \
  "${RUN_ROOT}/operator_materials" \
  "${RUN_ROOT}/evidence/00_baseline" \
  "${RUN_ROOT}/evidence/01_roles" \
  "${RUN_ROOT}/evidence/02_environment" \
  "${RUN_ROOT}/evidence/03_stage_1" \
  "${RUN_ROOT}/evidence/04_stage_2_3" \
  "${RUN_ROOT}/evidence/05_stage_4" \
  "${RUN_ROOT}/evidence/06_stage_5" \
  "${RUN_ROOT}/evidence/07_findings" \
  "${RUN_ROOT}/evidence/08_decision"

cp -a "${MATERIALS_SOURCE}/." "${RUN_ROOT}/operator_materials/"
(
  cd "${RUN_ROOT}/operator_materials"
  find . -type f -print0 | sort -z | xargs -0 -r sha256sum
) > "${RUN_ROOT}/evidence/00_baseline/operator_materials_manifest.sha256"

cat > "${RUN_ROOT}/evidence/02_environment/run_environment.env" <<ENVFILE
RUN_ID=${RUN_ID}
CACHE_POLICY=WARM_DECLARED
WORKSPACE=${RUN_ROOT}/workspace
EVIDENCE=${RUN_ROOT}/evidence
POKY_MOUNT=/work/poky:ro
META_OPENEMBEDDED_MOUNT=/work/meta-openembedded:ro
META_RASPBERRYPI_MOUNT=/work/meta-raspberrypi:ro
ENVFILE

ENV_FILE="${DOCKER_DIR}/.env"
[[ -f "${ENV_FILE}" ]] || die "docker/.env missing. Run scripts/init-directories.sh."
"${HOST_PYTHON}" - "${ENV_FILE}" "${RUN_ID}" <<'PYCODE'
from pathlib import Path
import sys
path = Path(sys.argv[1])
run_id = sys.argv[2]
lines = path.read_text(encoding="utf-8").splitlines()
out = []
seen = False
for line in lines:
    if line.startswith("WALKTHROUGH_RUN_ID="):
        out.append(f"WALKTHROUGH_RUN_ID={run_id}")
        seen = True
    else:
        out.append(line)
if not seen:
    out.append(f"WALKTHROUGH_RUN_ID={run_id}")
path.write_text("\n".join(out) + "\n", encoding="utf-8")
PYCODE

log "Walkthrough Run prepared: ${RUN_ID}"
printf 'Run root: %s\nOperator materials: %s\nEvidence: %s\n' \
  "${RUN_ROOT}" "${RUN_ROOT}/operator_materials" "${RUN_ROOT}/evidence"
