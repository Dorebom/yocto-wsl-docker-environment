#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
walkthrough_container_running || die "Walkthrough operator container is not running."
compose --profile walkthrough exec yocto-walkthrough-operator bash
