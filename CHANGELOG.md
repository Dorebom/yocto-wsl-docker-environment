# Changelog

## 1.1.8 - 2026-07-26

### Changed

- Reorganized current human-facing documentation under `docs/canonical/` and moved implementation, audit, release and validation process records under `docs/history/`.
- Kept `copilot-knowledge/` as the successor-developer knowledge base while pointing its validation source of truth to `docs/canonical/12_VALIDATION_REPORT.md`.
- Updated README, MOC, script references, tests and package manifest for the new paths.

### Added

- GitHub publication guide and current project-status document.
- `CONTRIBUTING.md`, `SECURITY.md` and GitHub Actions static validation.
- Additional ignore rules for IDE, Python, coverage and OS-generated files.

### Runtime

- No intentional Docker, Yocto, cache, Build Profile or Walkthrough runtime behavior change from v1.1.7.

## 1.1.7 - 2026-07-20

### Fixed

- Package ValidatorのShell検証をRepository-owned source（`setup.sh`と`scripts/`）のallowlistへ限定し、`workspace/`配下のYocto生成物・upstream `*.sh`を誤検査しないよう修正。
- Host Pythonをdeterministicに選択し、既定をUbuntu/WSLの`/usr/bin/python3`へ固定。`pyenv`/PATH shimとのInterpreter mismatchを診断し、`YOCTO_HOST_PYTHON`による明示overrideのみ許可。
- systemd integration評価用に`qemu-default`と`l2a-systemd` Build Profileを分離。`l2a-systemd`では`INIT_MANAGER = "systemd"`と`DISTRO_FEATURES(systemd, usrmerge)`をBuild前に検証。

### Added

- `version-fingerprint.sh`を追加し、Package Manifest / Git / Docker image / Poky / Build Profileの世代差を可視化。`status.sh`と`setup.sh`からも表示。
- `init-evidence.sh`を追加し、通常Live GateのRUN_ID生成、Evidence保存先write probe、最小Run metadata、Version fingerprint保存、Host→Container引継ぎを共通化。
- `init-build-l2a-systemd.sh`、`verify-build-profile.sh`およびProfile切替Regressionを追加。
- `verify-host-python.sh`およびHost Python/PyYAML preflightを追加。

### Compatibility

- `qemu-default`は従来の`/work/build-qemu`とPoky/Distro既定init policyを維持。
- Level 2A systemd Live評価は独立した`/work/build-l2a-live`を使用し、Level 1 buildを流用しない。
- v1.1.6から更新する既存環境では、旧Docker image tagを残さないため`FORCE_ENV_REGENERATE=1`でmanaged `docker/.env`を再生成することを推奨。

## 1.1.6 - 2026-07-16

### Added

- `copilot-knowledge/`へ仕様、Architecture、Design Decision、Build／Test、評価済みBaseline、変更規則、既知制約、Task Templateを追加。
- `.github/copilot-instructions.md`、`AGENTS.md`、path-specific instructionを追加。
- Copilot引継ぎKnowledgeと`VERSION`、local link、instruction frontmatterを静的検証へ追加。

### Runtime

- v1.1.5からの意図的なRuntime behavior変更なし。

## 1.1.5 - 2026-07-16

### Fixed

- `scripts/init-build-qemu.sh`が`config/local.conf.managed`を正本として使用するよう修正。
- 現行Package Version、Docker image tag、managed block markerのVersion管理を整理。
- `docker/.env`から実際には参照されない`USERNAME`と`POKY_BRANCH`を削除。
- Walkthrough教材Manifestを相対Pathで生成し、空Directoryで標準入力のhashが記録される問題を修正。
- `make validate`／`validate-package.sh`のHost依存PackageとPyYAML不足時の対処を明記。

## 1.1.4 - 2026-07-16

- docs内の説明文、見出し、案内文を日本語化。
- コマンド名、ファイル名、環境変数、Yocto/Docker固有用語、ログ例、コードは原文を維持。
- 不自然な全面直訳を避け、操作意図と安全条件が伝わる表現へ統一。

## 1.1.3 — 2026-07-16

### GitHub publication

- added MIT `LICENSE`
- added `THIRD_PARTY_NOTICES.md`
- added `.gitattributes` with LF normalization
- added README support policy, trademark notice, and license section

### Runtime

- no intentional runtime behavior change from v1.1.1


## 1.1.1 — 2026-07-16

### Documentation

- added `docs/00_MOC.md` as the top-level map and navigation hub
- added complete initial setup guide and purpose-based workflow guide
- added operations, persistence, cache, Evidence, and maintenance guide
- added a complete reference for all scripts, including prerequisites, parameters, examples, outputs, and failure handling
- added `scripts/README.md` for in-directory navigation
- expanded README navigation and linked all existing documents through the MOC
- added documentation layout validation to prevent the MOC and script reference from being omitted

### Runtime

- no intentional runtime behavior change from v1.1.0

## 1.1.0 — 2026-07-16

### Added

- exact Scarthgap commit locks for Poky, meta-openembedded, and meta-raspberrypi
- `clone-meta-raspberrypi.sh` and repository lock validation
- Raspberry Pi 4 initialization/build flow using `raspberrypi4-64`
- Independent Human Walkthrough operator Compose profile
- run-specific operator workspace, materials, and Evidence preparation
- operator isolation verification
- read-only Agent compatibility verification
- unified normal-service Evidence mount at `/work/evidence`
- host `lsblk`/`ip`/`getent` preflight and optional `lsusb` warning
- required container tools `iproute2`, `bzip2`, and `util-linux`

### Changed

- fixed container username to `yocto`
- aligned Walkthrough resource baseline to 16 GiB RAM and 150 GiB free disk
- repository checkout now uses detached exact commits
- deprecated Agent installer no longer copies files or patches source
- physical-media write remains outside ordinary Compose
- normal qemu development baseline remains 8 GiB RAM and 90 GiB free disk

### Removed

- legacy `extras/build_operator_agent_trial` source-mutation kit

### Compatibility

- preserves qemux86-64 build and QEMU slirp path
- preserves normal `yocto-build` container name
- preserves `/cache/downloads` and `/cache/sstate-cache`
- preserves Full E2E and FR-LIVE host scripts through fixed `yocto` user
