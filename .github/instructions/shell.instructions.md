---
applyTo: "scripts/**/*.sh,setup.sh"
---

Use Bash with `#!/usr/bin/env bash` and `set -euo pipefail`. Quote variable expansions and reuse `scripts/lib.sh` for common checks and logging.

When sourcing `oe-init-build-env`, disable nounset with `set +u` and restore the intended shell state afterward. Do not place a single quote inside a Host-side single-quoted `bash -lc` payload.

Preserve LF line endings and executable permission. Update usage text, script references, tests, and handoff knowledge when CLI behavior changes. Run `bash -n` and `make validate`.
