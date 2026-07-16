#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
if [[ "${1:-}" == "--down" ]]; then
  compose down
else
  compose stop
fi
