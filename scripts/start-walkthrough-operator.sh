#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
[[ -f "${DOCKER_DIR}/.env" ]] || die "docker/.env missing"
RUN_ID="$(awk -F= '$1=="WALKTHROUGH_RUN_ID" {print $2}' "${DOCKER_DIR}/.env")"
validate_run_id "${RUN_ID}"
RUN_ROOT="${PROJECT_ROOT}/walkthrough/runs/${RUN_ID}"
[[ -d "${RUN_ROOT}/operator_materials" && -d "${RUN_ROOT}/evidence" ]] || \
  die "Walkthrough Run not prepared: ${RUN_ID}"
compose --profile walkthrough up -d yocto-walkthrough-operator
"${SCRIPT_DIR}/verify-walkthrough-operator.sh"
compose --profile walkthrough ps
