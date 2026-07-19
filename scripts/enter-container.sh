#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

EVIDENCE_SCOPE=""
REQUESTED_RUN_ID=""
REUSE=0

usage() {
  cat <<'USAGE'
Usage: ./scripts/enter-container.sh [options]

Enter the normal yocto-build container.

Options:
  --evidence-scope NAME  Initialize a new canonical Evidence run before entry
  --run-id ID            Use an explicit Evidence RUN_ID (requires --evidence-scope)
  --reuse                Intentionally continue an existing explicit RUN_ID
  -h, --help             Show this help

Examples:
  ./scripts/enter-container.sh
  ./scripts/enter-container.sh --evidence-scope l2a-agt-live
  ./scripts/enter-container.sh --evidence-scope l2a-agt-live --run-id l2a-agt-live-20260719-130433 --reuse
USAGE
}

while (($#)); do
  case "$1" in
    --evidence-scope)
      [[ $# -ge 2 ]] || die "--evidence-scope requires a value"
      EVIDENCE_SCOPE="$2"; shift 2 ;;
    --run-id)
      [[ $# -ge 2 ]] || die "--run-id requires a value"
      REQUESTED_RUN_ID="$2"; shift 2 ;;
    --reuse) REUSE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown option: $1" ;;
  esac
done

container_running || die "yocto-build container is not running. Run scripts/start-container.sh."

if [[ -n "${REQUESTED_RUN_ID}" && -z "${EVIDENCE_SCOPE}" ]]; then
  die "--run-id requires --evidence-scope so the Evidence purpose remains explicit."
fi
if [[ "${REUSE}" == "1" && -z "${REQUESTED_RUN_ID}" ]]; then
  die "--reuse requires an explicit --run-id."
fi

if [[ -n "${EVIDENCE_SCOPE}" ]]; then
  init_evidence_run "${EVIDENCE_SCOPE}" "${REQUESTED_RUN_ID}" "" "${REUSE}"
  log "Entering container with Evidence RUN_ID=${RUN_ID}; host=${EVID_HOST}; container=${EVID_CONTAINER}"
elif [[ -n "${RUN_ID:-}" ]]; then
  validate_evidence_run_id "${RUN_ID}"
  EVID_SCOPE="${EVID_SCOPE:-manual}"
  EVID_CONTAINER="${EVID_CONTAINER:-/work/evidence/${RUN_ID}}"
fi

if [[ -n "${RUN_ID:-}" ]]; then
  compose exec \
    -e "RUN_ID=${RUN_ID}" \
    -e "EVID_SCOPE=${EVID_SCOPE:-manual}" \
    -e "EVID_ROOT=/work/evidence" \
    -e "EVID=${EVID_CONTAINER:-/work/evidence/${RUN_ID}}" \
    -e "EVID_CONTAINER=${EVID_CONTAINER:-/work/evidence/${RUN_ID}}" \
    yocto-build bash
else
  compose exec yocto-build bash
fi
