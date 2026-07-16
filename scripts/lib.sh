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
