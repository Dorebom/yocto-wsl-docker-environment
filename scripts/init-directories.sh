#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

ensure_wsl_linux_filesystem
HOST_UID="${YOCTO_UID:-${SUDO_UID:-$(id -u)}}"
HOST_GID="${YOCTO_GID:-${SUDO_GID:-$(id -g)}}"
PACKAGE_VERSION="$(<"${PROJECT_ROOT}/VERSION")"
[[ "${PACKAGE_VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "Invalid VERSION: ${PACKAGE_VERSION}"
[[ "${HOST_UID}" != "0" ]] || die "Container user cannot use UID 0. Run as a normal WSL user."

mkdir -p \
  "${PROJECT_ROOT}/workspace" \
  "${PROJECT_ROOT}/cache/downloads" \
  "${PROJECT_ROOT}/cache/sstate-cache" \
  "${PROJECT_ROOT}/artifacts/logs" \
  "${PROJECT_ROOT}/artifacts/evidence" \
  "${PROJECT_ROOT}/artifacts/images" \
  "${PROJECT_ROOT}/walkthrough/runs"

ENV_FILE="${DOCKER_DIR}/.env"
if [[ ! -f "${ENV_FILE}" || "${FORCE_ENV_REGENERATE:-0}" == "1" ]]; then
  cat > "${ENV_FILE}" <<ENVFILE
COMPOSE_PROJECT_NAME=yocto-docker-env
USER_UID=${HOST_UID}
USER_GID=${HOST_GID}
YOCTO_IMAGE=${YOCTO_IMAGE:-local/yocto-build:ubuntu24.04-scarthgap-v${PACKAGE_VERSION}}
YOCTO_OPERATOR_IMAGE=${YOCTO_OPERATOR_IMAGE:-local/yocto-walkthrough-operator:ubuntu24.04-scarthgap-v${PACKAGE_VERSION}}
WALKTHROUGH_RUN_ID=not-prepared
ENVFILE
  log "Generated ${ENV_FILE} with UID=${HOST_UID}, GID=${HOST_GID}"
else
  log "Preserved existing ${ENV_FILE}"
  current_image="$(sed -n 's/^YOCTO_IMAGE=//p' "${ENV_FILE}" | tail -1)"
  current_operator_image="$(sed -n 's/^YOCTO_OPERATOR_IMAGE=//p' "${ENV_FILE}" | tail -1)"
  expected_suffix="-v${PACKAGE_VERSION}"
  if [[ -n "${current_image}" && "${current_image}" != *"${expected_suffix}" ]] || \
     [[ -n "${current_operator_image}" && "${current_operator_image}" != *"${expected_suffix}" ]]; then
    warn "docker/.env may reference an older release image tag. Current package VERSION=${PACKAGE_VERSION}. Run FORCE_ENV_REGENERATE=1 ./setup.sh --skip-clone to regenerate managed image tags."
  fi
fi

if [[ "$(id -u)" == "0" ]]; then
  chown -R "${HOST_UID}:${HOST_GID}" \
    "${PROJECT_ROOT}/workspace" \
    "${PROJECT_ROOT}/cache" \
    "${PROJECT_ROOT}/artifacts" \
    "${PROJECT_ROOT}/walkthrough" \
    "${ENV_FILE}"
fi
log "Persistent directories are ready under ${PROJECT_ROOT}"
