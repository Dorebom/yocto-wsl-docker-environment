#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

SCOPE="manual"
REQUESTED_RUN_ID=""
REQUESTED_ROOT=""
REUSE=0
MODE="human"

usage() {
  cat <<'USAGE'
Usage: ./scripts/init-evidence.sh [options]

Initialize one isolated Evidence run and verify that its destination is writable.

Options:
  --scope NAME       Run purpose used in an auto-generated RUN_ID (default: manual)
  --run-id ID        Explicit immutable RUN_ID instead of auto-generation
  --root PATH        Override Evidence root (default: Host artifacts/evidence,
                     container /work/evidence)
  --reuse            Intentionally continue an existing RUN_ID
  --machine          Print machine-readable key=value output
  --shell            Print shell export statements for controlled automation
  --exec-shell       Start a child Bash with RUN_ID/EVID exported
  -h, --help         Show this help

Examples:
  ./scripts/init-evidence.sh --scope l2a-agt-live
  ./scripts/enter-container.sh --evidence-scope l2a-agt-live
  /opt/yocto-env/scripts/init-evidence.sh --scope l2a-agt-live --exec-shell
USAGE
}

while (($#)); do
  case "$1" in
    --scope)
      [[ $# -ge 2 ]] || die "--scope requires a value"
      SCOPE="$2"; shift 2 ;;
    --run-id)
      [[ $# -ge 2 ]] || die "--run-id requires a value"
      REQUESTED_RUN_ID="$2"; shift 2 ;;
    --root)
      [[ $# -ge 2 ]] || die "--root requires a value"
      REQUESTED_ROOT="$2"; shift 2 ;;
    --reuse) REUSE=1; shift ;;
    --machine) MODE="machine"; shift ;;
    --shell) MODE="shell"; shift ;;
    --exec-shell) MODE="exec-shell"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown option: $1" ;;
  esac
done

init_evidence_run "${SCOPE}" "${REQUESTED_RUN_ID}" "${REQUESTED_ROOT}" "${REUSE}"

case "${MODE}" in
  machine)
    printf 'RUN_ID=%s\n' "${RUN_ID}"
    printf 'EVID_SCOPE=%s\n' "${EVID_SCOPE}"
    printf 'EVID_ROOT=%s\n' "${EVID_ROOT}"
    printf 'EVID=%s\n' "${EVID}"
    printf 'EVID_HOST=%s\n' "${EVID_HOST}"
    printf 'EVID_CONTAINER=%s\n' "${EVID_CONTAINER}"
    ;;
  shell)
    printf 'export RUN_ID=%q\n' "${RUN_ID}"
    printf 'export EVID_SCOPE=%q\n' "${EVID_SCOPE}"
    printf 'export EVID_ROOT=%q\n' "${EVID_ROOT}"
    printf 'export EVID=%q\n' "${EVID}"
    printf 'export EVID_HOST=%q\n' "${EVID_HOST}"
    printf 'export EVID_CONTAINER=%q\n' "${EVID_CONTAINER}"
    ;;
  exec-shell)
    printf 'Evidence initialized: RUN_ID=%s EVID=%s\n' "${RUN_ID}" "${EVID}" >&2
    exec bash
    ;;
  human)
    cat <<EOF2
Evidence initialized:
  RUN_ID         : ${RUN_ID}
  scope          : ${EVID_SCOPE}
  current path   : ${EVID}
  Host path      : ${EVID_HOST}
  Container path : ${EVID_CONTAINER}
  write probe    : PASS
EOF2
    ;;
esac
