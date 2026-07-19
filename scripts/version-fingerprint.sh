#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

MODE="human"
case "${1:-}" in
  "") ;;
  --machine) MODE="machine" ;;
  -h|--help)
    cat <<'USAGE'
Usage: ./scripts/version-fingerprint.sh [--machine]

Print a deterministic environment/version fingerprint containing package identity,
Git state, Docker image identity, pinned/actual Poky revision, and known Build
Profile configuration. The command is read-only and tolerates unavailable Docker,
repositories, and uninitialized build directories.
USAGE
    exit 0
    ;;
  *) die "Unknown option: $1" ;;
esac

sanitize_value() {
  local value="${1:-}"
  value="${value//$'\n'/ }"
  value="${value//$'\r'/ }"
  printf '%s' "${value}"
}

read_env_value() {
  local key="$1" file="$2"
  [[ -f "${file}" ]] || return 1
  awk -F= -v key="${key}" '$1 == key {sub(/^[^=]*=/, ""); print; exit}' "${file}"
}

read_profile_marker() {
  local local_conf="$1"
  [[ -f "${local_conf}" ]] || { printf '%s\n' 'missing'; return; }
  local value
  value="$(sed -nE 's/^[[:space:]]*#[[:space:]]*BUILD_PROFILE[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' "${local_conf}" | tail -1)"
  printf '%s\n' "${value:-unmarked}"
}

read_init_manager_config() {
  local local_conf="$1"
  [[ -f "${local_conf}" ]] || { printf '%s\n' 'missing'; return; }
  local value
  value="$(sed -nE 's/^[[:space:]]*INIT_MANAGER[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' "${local_conf}" | tail -1)"
  printf '%s\n' "${value:-default}"
}

read_machine_config() {
  local local_conf="$1"
  [[ -f "${local_conf}" ]] || { printf '%s\n' 'missing'; return; }
  local value
  value="$(sed -nE 's/^[[:space:]]*MACHINE[[:space:]]*(\?\?|\?)?=[[:space:]]*"([^"]+)".*/\2/p' "${local_conf}" | tail -1)"
  printf '%s\n' "${value:-unknown}"
}

PACKAGE_VERSION="$(<"${PROJECT_ROOT}/VERSION")"
PACKAGE_MANIFEST_SHA256="missing"
if [[ -f "${PROJECT_ROOT}/MANIFEST.sha256" ]]; then
  PACKAGE_MANIFEST_SHA256="$(sha256sum "${PROJECT_ROOT}/MANIFEST.sha256" | awk '{print $1}')"
fi

PROJECT_SOURCE_KIND="archive"
PROJECT_GIT_COMMIT="unavailable"
PROJECT_GIT_DIRTY="unavailable"
if git -C "${PROJECT_ROOT}" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  PROJECT_SOURCE_KIND="git"
  PROJECT_GIT_COMMIT="$(git -C "${PROJECT_ROOT}" rev-parse HEAD 2>/dev/null || printf 'unavailable')"
  if [[ -n "$(git -C "${PROJECT_ROOT}" status --porcelain 2>/dev/null || true)" ]]; then
    PROJECT_GIT_DIRTY="true"
  else
    PROJECT_GIT_DIRTY="false"
  fi
fi

load_repository_lock
POKY_EXPECTED_REVISION="${POKY_REVISION}"
POKY_ACTUAL_REVISION="missing"
POKY_DIRTY="unavailable"
if [[ -d "${PROJECT_ROOT}/workspace/poky/.git" ]]; then
  POKY_ACTUAL_REVISION="$(git -C "${PROJECT_ROOT}/workspace/poky" rev-parse HEAD 2>/dev/null || printf 'unavailable')"
  if [[ -n "$(git -C "${PROJECT_ROOT}/workspace/poky" status --porcelain 2>/dev/null || true)" ]]; then
    POKY_DIRTY="true"
  else
    POKY_DIRTY="false"
  fi
fi

ENV_FILE="${DOCKER_DIR}/.env"
DOCKER_IMAGE_REF="$(read_env_value YOCTO_IMAGE "${ENV_FILE}" 2>/dev/null || true)"
DOCKER_IMAGE_REF="${DOCKER_IMAGE_REF:-local/yocto-build:ubuntu24.04-scarthgap-v${PACKAGE_VERSION}}"
DOCKER_IMAGE_ID="unavailable"
RUNNING_CONTAINER_IMAGE_ID="not-running"
if command -v docker >/dev/null 2>&1; then
  DOCKER_IMAGE_ID="$(docker image inspect --format '{{.Id}}' "${DOCKER_IMAGE_REF}" 2>/dev/null || printf 'unavailable')"
  RUNNING_CONTAINER_IMAGE_ID="$(docker inspect --format '{{.Image}}' yocto-build 2>/dev/null || printf 'not-running')"
fi

QEMU_DEFAULT_CONF="${PROJECT_ROOT}/workspace/build-qemu/conf/local.conf"
L2A_SYSTEMD_CONF="${PROJECT_ROOT}/workspace/build-l2a-live/conf/local.conf"
QEMU_DEFAULT_PROFILE_MARKER="$(read_profile_marker "${QEMU_DEFAULT_CONF}")"
QEMU_DEFAULT_MACHINE="$(read_machine_config "${QEMU_DEFAULT_CONF}")"
QEMU_DEFAULT_INIT_MANAGER="$(read_init_manager_config "${QEMU_DEFAULT_CONF}")"
L2A_SYSTEMD_PROFILE_MARKER="$(read_profile_marker "${L2A_SYSTEMD_CONF}")"
L2A_SYSTEMD_MACHINE="$(read_machine_config "${L2A_SYSTEMD_CONF}")"
L2A_SYSTEMD_INIT_MANAGER="$(read_init_manager_config "${L2A_SYSTEMD_CONF}")"

canonical_lines() {
  cat <<EOF2
PACKAGE_VERSION=$(sanitize_value "${PACKAGE_VERSION}")
PACKAGE_MANIFEST_SHA256=$(sanitize_value "${PACKAGE_MANIFEST_SHA256}")
PROJECT_SOURCE_KIND=$(sanitize_value "${PROJECT_SOURCE_KIND}")
PROJECT_GIT_COMMIT=$(sanitize_value "${PROJECT_GIT_COMMIT}")
PROJECT_GIT_DIRTY=$(sanitize_value "${PROJECT_GIT_DIRTY}")
DOCKER_IMAGE_REF=$(sanitize_value "${DOCKER_IMAGE_REF}")
DOCKER_IMAGE_ID=$(sanitize_value "${DOCKER_IMAGE_ID}")
RUNNING_CONTAINER_IMAGE_ID=$(sanitize_value "${RUNNING_CONTAINER_IMAGE_ID}")
POKY_EXPECTED_REVISION=$(sanitize_value "${POKY_EXPECTED_REVISION}")
POKY_ACTUAL_REVISION=$(sanitize_value "${POKY_ACTUAL_REVISION}")
POKY_DIRTY=$(sanitize_value "${POKY_DIRTY}")
QEMU_DEFAULT_PROFILE_MARKER=$(sanitize_value "${QEMU_DEFAULT_PROFILE_MARKER}")
QEMU_DEFAULT_MACHINE=$(sanitize_value "${QEMU_DEFAULT_MACHINE}")
QEMU_DEFAULT_INIT_MANAGER=$(sanitize_value "${QEMU_DEFAULT_INIT_MANAGER}")
L2A_SYSTEMD_PROFILE_MARKER=$(sanitize_value "${L2A_SYSTEMD_PROFILE_MARKER}")
L2A_SYSTEMD_MACHINE=$(sanitize_value "${L2A_SYSTEMD_MACHINE}")
L2A_SYSTEMD_INIT_MANAGER=$(sanitize_value "${L2A_SYSTEMD_INIT_MANAGER}")
EOF2
}

CANONICAL="$(canonical_lines)"
ENVIRONMENT_FINGERPRINT_SHA256="$(printf '%s\n' "${CANONICAL}" | sha256sum | awk '{print $1}')"

if [[ "${MODE}" == "machine" ]]; then
  printf '%s\n' "${CANONICAL}"
  printf 'ENVIRONMENT_FINGERPRINT_SHA256=%s\n' "${ENVIRONMENT_FINGERPRINT_SHA256}"
  exit 0
fi

cat <<EOF2
Package version          : ${PACKAGE_VERSION}
Package manifest SHA-256 : ${PACKAGE_MANIFEST_SHA256}
Project source           : ${PROJECT_SOURCE_KIND}
Project Git commit       : ${PROJECT_GIT_COMMIT}
Project Git dirty        : ${PROJECT_GIT_DIRTY}
Docker image ref         : ${DOCKER_IMAGE_REF}
Docker image ID          : ${DOCKER_IMAGE_ID}
Running container image  : ${RUNNING_CONTAINER_IMAGE_ID}
Poky expected revision   : ${POKY_EXPECTED_REVISION}
Poky actual revision     : ${POKY_ACTUAL_REVISION}
Poky dirty               : ${POKY_DIRTY}
qemu-default profile     : marker=${QEMU_DEFAULT_PROFILE_MARKER} machine=${QEMU_DEFAULT_MACHINE} init=${QEMU_DEFAULT_INIT_MANAGER}
l2a-systemd profile      : marker=${L2A_SYSTEMD_PROFILE_MARKER} machine=${L2A_SYSTEMD_MACHINE} init=${L2A_SYSTEMD_INIT_MANAGER}
Environment fingerprint  : ${ENVIRONMENT_FINGERPRINT_SHA256}
EOF2
