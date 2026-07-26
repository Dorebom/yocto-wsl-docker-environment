# Agent Instructions

## Required reading

1. `copilot-knowledge/00_MOC.md`
2. Task-relevant files in `copilot-knowledge/`
3. Current implementation and tests
4. `docs/canonical/12_VALIDATION_REPORT.md`

Do not use historical implementation or documentation reports as the current source of truth.

## Work sequence

1. Identify the requirement and related Design Decision IDs.
2. Inspect the smallest relevant implementation surface.
3. State whether the change affects runtime, configuration, validation, or documentation.
4. Preserve the security and isolation boundaries.
5. Add or update regression validation.
6. Run `make validate`.
7. Run affected Docker／BitBake／QEMU／Walkthrough tests when available.
8. Update versioned release knowledge and package manifest.

## Non-negotiable constraints

- Do not silently update pinned repositories.
- Do not build as root.
- Do not merge the normal build and independent walkthrough trust boundaries.
- Do not add broad Host device access to Compose.
- Do not rewrite external Agent source during compatibility checks.
- Do not claim PASS for tests that were not run.
- Do not delete caches as the first troubleshooting action.

Detailed rules and acceptance criteria are in `copilot-knowledge/06_CHANGE_RULES_AND_ACCEPTANCE.md`.
