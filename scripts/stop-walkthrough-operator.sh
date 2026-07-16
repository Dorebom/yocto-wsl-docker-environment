#!/usr/bin/env bash
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
compose --profile walkthrough stop yocto-walkthrough-operator
compose --profile walkthrough rm -f yocto-walkthrough-operator
