#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

require_command docker
args=(build)
if [[ "${NO_CACHE:-0}" == "1" ]]; then
  args+=(--no-cache)
fi
compose "${args[@]}"
