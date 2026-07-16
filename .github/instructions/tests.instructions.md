---
applyTo: "tests/**,scripts/validate-package.sh"
---

Add regression checks for every changed invariant. Validation must fail clearly when required files, canonical-source relationships, security boundaries, instruction files, or documentation links regress.

Do not weaken or remove an assertion only to make a change pass. Distinguish static validation from Docker／BitBake／QEMU／hardware execution. Keep `make validate` usable on the documented Host dependencies.
