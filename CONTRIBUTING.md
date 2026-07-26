# Contributing

Thank you for improving this Repository.

## Development rules

1. Read [docs/canonical/00_MOC.md](docs/canonical/00_MOC.md) and [copilot-knowledge/00_MOC.md](copilot-knowledge/00_MOC.md).
2. Do not silently change pinned Repository revisions.
3. Preserve the non-root build user, cache layout and Walkthrough isolation boundary.
4. Add or update regression coverage for behavior changes.
5. Run `make validate` before submitting a pull request.
6. Do not commit generated Workspace, cache, image, log, Evidence, credential or `.env` files.

## Pull requests

Describe the requirement, affected paths, validation performed and any validation that was not available. Do not state that Docker, BitBake, QEMU or hardware tests passed unless they were actually run.
