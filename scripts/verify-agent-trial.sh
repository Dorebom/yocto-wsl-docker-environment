#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
exec "${SCRIPT_DIR}/verify-agent-readonly.sh" "$@"
