# Repository instructions for GitHub Copilot

Before editing, read `copilot-knowledge/00_MOC.md` and the task-relevant knowledge documents. Trust the implementation, configuration, tests, `VERSION`, and current `docs/canonical/12_VALIDATION_REPORT.md` over historical reports.

This repository builds and tests Yocto Project Scarthgap in Docker on WSL2. Preserve these invariants:

- Keep the fixed non-root container user `yocto` and Host UID/GID mapping.
- Do not change repository revisions outside an explicit lock-update task.
- Treat `config/local.conf.managed` and `config/local.conf.rpi4.managed` as canonical managed configuration.
- Keep qemux86-64 and Raspberry Pi 4 build directories separate.
- Source `oe-init-build-env` only while nounset is disabled with `set +u`.
- Do not add `privileged: true`, `/dev:/dev`, Docker socket mounts, or physical-media writes to the normal Compose services.
- Do not expose Agent, Verification, normal Artifacts, or past Evidence to the Walkthrough Operator.
- Do not modify external Agent source during read-only compatibility validation.
- Never report an unexecuted Docker, BitBake, QEMU, hardware, or media test as PASS.

Use Japanese for explanatory documentation while preserving commands, paths, identifiers, logs, and Yocto/Docker terminology. Under `docs/`, keep two-digit filename numbering consistent with the H1 number.

For package changes, update the affected tests and knowledge, `VERSION`, `CHANGELOG.md`, `docs/canonical/12_VALIDATION_REPORT.md`, and `MANIFEST.sha256`. Run `make validate` before completion. Run the affected live workflow when the environment permits; otherwise record it as NOT EXECUTED with the reason.
