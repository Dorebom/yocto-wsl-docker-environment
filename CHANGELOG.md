# Changelog

## P2 maintenance additions (2026-07-19)

- Run固有Evidenceの初期化を`init-evidence.sh`へ共通化し、RUN_ID生成、保存先write probe、最小Run metadata、Version fingerprint保存、Host→Container環境引継ぎを標準化。
- 既存Run IDの暗黙再利用を拒否し、`--reuse`を明示した場合だけ継続可能にした。

## P1 maintenance additions (2026-07-19)

- Version fingerprintを追加し、Package Manifest hash / Git / Docker image / Poky / Build Profileの世代差を`status.sh`から可視化。

## Unreleased

### Added

- `qemu-default` / `l2a-systemd` Build Profileを導入し、Build Directoryとinit policyを評価目的ごとに分離。
- `l2a-systemd`用managed config、`init-build-l2a-systemd.sh`、`verify-build-profile.sh`を追加。
- Profile切替時に旧managed blockを除去し、`l2a-systemd`では`INIT_MANAGER=systemd`と`DISTRO_FEATURES(systemd, usrmerge)`を実効値でpreflightするRegressionを追加。

### Fixed

- Host側Pythonをdeterministicに選択するpolicyを導入。既定はUbuntu/WSLの`/usr/bin/python3`を使用し、`pyenv`/PATH shimによるInterpreterのすり替わりを防止。
- `YOCTO_HOST_PYTHON`による明示override、PyYAMLの実Interpreter診断、`verify-host-python.sh`、PATH shim regressionを追加。
- `scripts/validate-package.sh`のShell syntax検証をRepository-owned source（`setup.sh`と`scripts/`）のallowlistへ限定し、`workspace/`配下のYocto生成物・展開済みupstream sourceを誤って`bash -n`しないよう修正。
- `tests/test_layout.py`も同じallowlistを共有する設計へ変更し、`workspace/`、`cache/`、`artifacts/`、`walkthrough/runs/`がShell validation scopeへ混入しないRegression Guardを追加。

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
