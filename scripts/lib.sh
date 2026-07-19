#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
DOCKER_DIR="${PROJECT_ROOT}/docker"
REPOSITORY_LOCK="${PROJECT_ROOT}/config/repositories.lock.env"

log() { printf '\033[1;32m[INFO]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

require_command() {
  command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"
}

load_repository_lock() {
  [[ -f "${REPOSITORY_LOCK}" ]] || die "Repository lock missing: ${REPOSITORY_LOCK}"
  # shellcheck disable=SC1090
  source "${REPOSITORY_LOCK}"
}

compose() {
  [[ -f "${DOCKER_DIR}/.env" ]] || die "docker/.env not found. Run ./setup.sh or scripts/init-directories.sh first."
  (cd "${DOCKER_DIR}" && docker compose --env-file .env "$@")
}

ensure_wsl_linux_filesystem() {
  local resolved
  resolved="$(realpath -- "${PROJECT_ROOT}")"
  if [[ "${resolved}" == /mnt/* ]] && [[ "${ALLOW_WINDOWS_FS:-0}" != "1" ]]; then
    die "Project is under ${resolved}. Move it under the WSL Linux filesystem (for example ~/yocto-docker-env). To override intentionally, set ALLOW_WINDOWS_FS=1."
  fi
}

container_running() {
  compose ps --status running --services 2>/dev/null | grep -qx "yocto-build"
}

walkthrough_container_running() {
  compose --profile walkthrough ps --status running --services 2>/dev/null | grep -qx "yocto-walkthrough-operator"
}

validate_run_id() {
  [[ "$1" =~ ^human-walkthrough-[0-9]{8}-[0-9]{6}$ ]] || \
    die "Invalid walkthrough Run ID: $1 (expected human-walkthrough-YYYYMMDD-HHMMSS)"
}

git_repository_state() {
  local name="$1" path="$2" expected="$3"
  [[ -d "${path}/.git" ]] || die "${name} repository missing: ${path}"
  local actual dirty
  actual="$(git -C "${path}" rev-parse HEAD)"
  dirty="$(git -C "${path}" status --porcelain)"
  [[ "${actual}" == "${expected}" ]] || die "${name} revision mismatch: expected=${expected}, actual=${actual}"
  [[ -z "${dirty}" ]] || die "${name} working tree is dirty: ${path}"
  printf '%s revision=%s clean=true\n' "${name}" "${actual}"
}

validate_build_profile() {
  case "$1" in
    qemu-default|l2a-systemd) ;;
    *) die "Unsupported BUILD_PROFILE: $1 (supported: qemu-default, l2a-systemd)" ;;
  esac
}

build_profile_default_dir() {
  case "$1" in
    qemu-default) printf '%s\n' '/work/build-qemu' ;;
    l2a-systemd) printf '%s\n' '/work/build-l2a-live' ;;
    *) die "Unsupported BUILD_PROFILE: $1 (supported: qemu-default, l2a-systemd)" ;;
  esac
}

build_profile_template() {
  case "$1" in
    qemu-default) printf '%s\n' '/opt/yocto-env/config/local.conf.managed' ;;
    l2a-systemd) printf '%s\n' '/opt/yocto-env/config/local.conf.l2a-systemd.managed' ;;
    *) die "Unsupported BUILD_PROFILE: $1 (supported: qemu-default, l2a-systemd)" ;;
  esac
}



# Resolve the Host-side Python interpreter deterministically.
# Policy:
#   1. YOCTO_HOST_PYTHON explicitly selects an interpreter.
#   2. Otherwise prefer /usr/bin/python3 on Ubuntu/WSL so apt-installed
#      modules (for example python3-yaml) are resolved by the same interpreter.
#   3. Only if /usr/bin/python3 does not exist, fall back to PATH python3.
# Container-side Python is intentionally outside this policy.
resolve_host_python() {
  local candidate="${YOCTO_HOST_PYTHON:-}"

  if [[ -n "${candidate}" ]]; then
    if [[ "${candidate}" == */* ]]; then
      [[ -x "${candidate}" ]] || die "YOCTO_HOST_PYTHON is not executable: ${candidate}"
    else
      candidate="$(command -v -- "${candidate}" 2>/dev/null || true)"
      [[ -n "${candidate}" ]] || die "YOCTO_HOST_PYTHON command not found: ${YOCTO_HOST_PYTHON}"
    fi
  elif [[ -x /usr/bin/python3 ]]; then
    candidate=/usr/bin/python3
  else
    candidate="$(command -v python3 2>/dev/null || true)"
    [[ -n "${candidate}" ]] || die "Host Python 3 not found. Install Ubuntu package 'python3' or set YOCTO_HOST_PYTHON to an explicit interpreter."
  fi

  "${candidate}" -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 9) else 1)' >/dev/null 2>&1 || \
    die "Host Python must be Python 3.9 or newer: ${candidate}"
  printf '%s\n' "${candidate}"
}

verify_host_python() {
  local require_yaml="${1:-0}"
  local selected path_python selected_real path_real version yaml_version
  selected="$(resolve_host_python)"
  selected_real="$("${selected}" -c 'import os,sys; print(os.path.realpath(sys.executable))')"
  version="$("${selected}" -c 'import platform; print(platform.python_version())')"
  path_python="$(command -v python3 2>/dev/null || true)"
  path_real=""
  if [[ -n "${path_python}" ]]; then
    path_real="$("${path_python}" -c 'import os,sys; print(os.path.realpath(sys.executable))' 2>/dev/null || true)"
  fi

  log "Host Python selected: ${selected_real} (Python ${version})"
  if [[ -n "${path_python}" && "${path_real}" != "${selected_real}" ]]; then
    warn "PATH python3 resolves to ${path_python} (${path_real:-unresolved}) but is intentionally ignored. Set YOCTO_HOST_PYTHON explicitly to override the default policy."
  fi

  if [[ "${require_yaml}" == "1" ]]; then
    if ! yaml_version="$("${selected}" -c 'import yaml; print(yaml.__version__)' 2>/dev/null)"; then
      printf '%s\n' \
        "Selected Host Python: ${selected_real}" \
        "PATH python3: ${path_python:-<not found>}" \
        "PyYAML import: FAILED" >&2
      die "PyYAML is required in the selected Host Python. On Ubuntu/WSL install 'python3-yaml' for /usr/bin/python3, or set YOCTO_HOST_PYTHON to an interpreter that has PyYAML."
    fi
    log "Host PyYAML: ${yaml_version}"
  fi
}


# Canonical Evidence run initialization shared by Host-side tooling and the
# normal yocto-build container. Evidence runs are isolated by RUN_ID so logs
# from separate verification attempts cannot be mixed accidentally.
validate_evidence_run_id() {
  local run_id="${1:-}"
  [[ -n "${run_id}" ]] || die "Evidence RUN_ID must not be empty."
  [[ ${#run_id} -le 128 ]] || die "Evidence RUN_ID is too long (max 128): ${run_id}"
  [[ "${run_id}" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]] || \
    die "Invalid Evidence RUN_ID: ${run_id} (allowed: A-Z a-z 0-9 . _ -; must start alphanumeric)"
  [[ "${run_id}" != "." && "${run_id}" != ".." && "${run_id}" != *".."* ]] || \
    die "Invalid Evidence RUN_ID traversal sequence: ${run_id}"
}

validate_evidence_scope() {
  local scope="${1:-}"
  [[ -n "${scope}" ]] || die "Evidence scope must not be empty."
  [[ ${#scope} -le 64 ]] || die "Evidence scope is too long (max 64): ${scope}"
  [[ "${scope}" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]] || \
    die "Invalid Evidence scope: ${scope} (allowed: A-Z a-z 0-9 . _ -; must start alphanumeric)"
  [[ "${scope}" != "." && "${scope}" != ".." && "${scope}" != *".."* ]] || \
    die "Invalid Evidence scope traversal sequence: ${scope}"
}

evidence_context() {
  if [[ "${PROJECT_ROOT}" == "/opt/yocto-env" || "${YOCTO_EVIDENCE_CONTEXT:-}" == "container" ]]; then
    printf '%s\n' 'container'
  else
    printf '%s\n' 'host'
  fi
}

evidence_default_root() {
  if [[ -n "${YOCTO_EVIDENCE_ROOT:-}" ]]; then
    printf '%s\n' "${YOCTO_EVIDENCE_ROOT}"
  elif [[ "$(evidence_context)" == "container" ]]; then
    printf '%s\n' '/work/evidence'
  else
    printf '%s\n' "${PROJECT_ROOT}/artifacts/evidence"
  fi
}

generate_evidence_run_id() {
  local scope="$1" root="$2" base candidate counter
  validate_evidence_scope "${scope}"
  base="${scope}-$(date +%Y%m%d-%H%M%S)"
  candidate="${base}"
  counter=1
  while [[ -e "${root}/${candidate}" ]]; do
    printf -v candidate '%s-%02d' "${base}" "${counter}"
    counter=$((counter + 1))
  done
  printf '%s\n' "${candidate}"
}

init_evidence_run() {
  local scope="${1:-manual}" requested_run_id="${2:-}" requested_root="${3:-}" reuse="${4:-0}"
  local root run_id context marker created_utc created_local fingerprint_script evidence_preexisted

  validate_evidence_scope "${scope}"
  root="${requested_root:-$(evidence_default_root)}"
  mkdir -p "${root}"
  root="$(cd -- "${root}" && pwd -P)"
  [[ -w "${root}" ]] || die "Evidence root is not writable: ${root}"

  if [[ -n "${requested_run_id}" ]]; then
    run_id="${requested_run_id}"
    validate_evidence_run_id "${run_id}"
  else
    run_id="$(generate_evidence_run_id "${scope}" "${root}")"
  fi

  EVID_ROOT="${root}"
  RUN_ID="${run_id}"
  EVID_SCOPE="${scope}"
  EVID="${EVID_ROOT}/${RUN_ID}"
  context="$(evidence_context)"

  evidence_preexisted=0
  [[ -e "${EVID}" ]] && evidence_preexisted=1
  if [[ "${evidence_preexisted}" == "1" && "${reuse}" != "1" ]]; then
    die "Evidence RUN_ID already exists and cannot be reused implicitly: ${RUN_ID}. Use --reuse only when intentionally continuing the same run."
  fi
  mkdir -p "${EVID}"
  [[ -d "${EVID}" && -w "${EVID}" ]] || die "Evidence directory is not writable: ${EVID}"

  marker="${EVID}/.evidence-run"
  if [[ "${evidence_preexisted}" == "1" && "${reuse}" == "1" && ! -f "${marker}" ]]; then
    die "Refusing to reuse an existing directory without an Evidence marker: ${EVID}"
  fi
  if [[ -f "${marker}" ]]; then
    grep -Fxq "RUN_ID=${RUN_ID}" "${marker}" || die "Evidence marker RUN_ID mismatch: ${marker}"
    grep -Fxq "EVID_SCOPE=${EVID_SCOPE}" "${marker}" || die "Evidence marker scope mismatch: ${marker}"
  else
    printf 'RUN_ID=%s\nEVID_SCOPE=%s\n' "${RUN_ID}" "${EVID_SCOPE}" > "${marker}"
  fi

  # Explicit write/read/delete probe. This catches missing mounts and wrong UID/GID
  # before a long BitBake/Live Gate run starts writing evidence.
  printf 'evidence-write-test\n' > "${EVID}/.write-test"
  grep -Fxq 'evidence-write-test' "${EVID}/.write-test" || die "Evidence write/read probe failed: ${EVID}"
  rm -f "${EVID}/.write-test"

  created_utc="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  created_local="$(date +%Y-%m-%dT%H:%M:%S%z)"
  if [[ ! -f "${EVID}/00_run_environment.env" || "${reuse}" != "1" ]]; then
    {
      printf 'RUN_ID=%q\n' "${RUN_ID}"
      printf 'EVID_SCOPE=%q\n' "${EVID_SCOPE}"
      printf 'EVID_ROOT=%q\n' "${EVID_ROOT}"
      printf 'EVID=%q\n' "${EVID}"
      printf 'EVIDENCE_CONTEXT=%q\n' "${context}"
      printf 'CREATED_AT_UTC=%q\n' "${created_utc}"
      printf 'CREATED_AT_LOCAL=%q\n' "${created_local}"
      printf 'USER=%q\n' "${USER:-unknown}"
      printf 'UID=%q\n' "$(id -u)"
      printf 'GID=%q\n' "$(id -g)"
      printf 'HOSTNAME=%q\n' "$(hostname 2>/dev/null || printf unknown)"
      printf 'PWD=%q\n' "${PWD}"
      printf 'BUILD_PROFILE=%q\n' "${BUILD_PROFILE:-unset}"
      printf 'BUILD_DIR=%q\n' "${BUILD_DIR:-unset}"
      printf 'MACHINE=%q\n' "${MACHINE:-unset}"
      printf 'TARGET=%q\n' "${TARGET:-unset}"
    } > "${EVID}/00_run_environment.env"
  fi

  fingerprint_script="${SCRIPT_DIR}/version-fingerprint.sh"
  if [[ "${context}" == "host" && -x "${fingerprint_script}" && -f "${PROJECT_ROOT}/VERSION" ]]; then
    "${fingerprint_script}" --machine > "${EVID}/01_version_fingerprint.env" 2> "${EVID}/01_version_fingerprint.stderr" || true
    [[ -s "${EVID}/01_version_fingerprint.stderr" ]] || rm -f "${EVID}/01_version_fingerprint.stderr"
  fi

  printf '%s\n' "${RUN_ID}" > "${EVID_ROOT}/.latest-run"

  if [[ "${context}" == "container" ]]; then
    EVID_CONTAINER="${EVID}"
    EVID_HOST="unavailable"
  else
    EVID_HOST="${EVID}"
    EVID_CONTAINER="/work/evidence/${RUN_ID}"
  fi
  export RUN_ID EVID_SCOPE EVID_ROOT EVID EVID_HOST EVID_CONTAINER
}
