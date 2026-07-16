#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
warn "install-agent-trial-kit.sh is deprecated in v1.1.0; no files or patches will be installed."
exec "${SCRIPT_DIR}/verify-agent-readonly.sh" "$@"
