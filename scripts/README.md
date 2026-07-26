# scripts Directory Guide

このDirectoryには、WSLホスト側から実行する操作スクリプトが入っています。原則として、`scripts/*.sh`は**プロジェクトルートからWSLホスト上で実行**します。例外として`init-evidence.sh`は、通常Container内にread-only mountされた`/opt/yocto-env/scripts/init-evidence.sh`からも使用できます。

全スクリプトの詳細は[`../docs/canonical/06_SCRIPTS_REFERENCE.md`](../docs/canonical/06_SCRIPTS_REFERENCE.md)を参照してください。

## 検証用Host依存Package

```bash
sudo apt install -y make python3 python3-yaml coreutils
```

## 最初に使うもの

```bash
./setup.sh
./scripts/validate-package.sh
./scripts/status.sh
./scripts/version-fingerprint.sh
./scripts/init-evidence.sh --scope manual
```

## 分類

| 分類 | スクリプト |
|---|---|
| 共通基盤 | `lib.sh`, `init-directories.sh`, `verify-host.sh`, `validate-package.sh`, `init-evidence.sh` |
| Repository | `clone-poky.sh`, `clone-meta-openembedded.sh`, `clone-meta-raspberrypi.sh`, `verify-repositories.sh` |
| Container / Identity | `build-container.sh`, `start-container.sh`, `verify-container.sh`, `enter-container.sh`, `stop-container.sh`, `status.sh`, `version-fingerprint.sh` |
| QEMU / Build Profile | `init-build-qemu.sh`, `init-build-l2a-systemd.sh`, `verify-build-profile.sh`, `build-qemu.sh`, `run-qemu.sh`, `add-meta-openembedded-layers.sh` |
| Raspberry Pi 4 | `init-build-rpi4.sh`, `build-rpi4.sh` |
| Agent | `verify-agent-readonly.sh`, `install-agent-trial-kit.sh`, `verify-agent-trial.sh` |
| Walkthrough | `prepare-walkthrough-run.sh`, `build-walkthrough-container.sh`, `start-walkthrough-operator.sh`, `verify-walkthrough-operator.sh`, `enter-walkthrough-operator.sh`, `stop-walkthrough-operator.sh` |

## 実行例

以下はすべてプロジェクトルートで実行します。

```bash
# qemu
./scripts/init-directories.sh
./scripts/clone-poky.sh
./scripts/build-container.sh
./scripts/start-container.sh
./scripts/init-build-qemu.sh
./scripts/build-qemu.sh core-image-minimal

# Live Gate with isolated Evidence
./scripts/enter-container.sh --evidence-scope l2a-agt-live

# Level 2A systemd integration profile
./scripts/init-build-l2a-systemd.sh
BUILD_PROFILE=l2a-systemd BUILD_DIR=/work/build-l2a-live ./scripts/verify-build-profile.sh
./scripts/run-qemu.sh

# RPi4
./scripts/clone-meta-openembedded.sh
./scripts/clone-meta-raspberrypi.sh
./scripts/init-build-rpi4.sh
./scripts/build-rpi4.sh core-image-minimal
```

## v1.1.7以降で追加・変更された運用入口

- `verify-host-python.sh`: Host PythonとPyYAMLのInterpreter整合を事前確認
- `version-fingerprint.sh`: Package/Git/Docker/Poky/Profileの世代を一括識別
- `init-build-l2a-systemd.sh` + `verify-build-profile.sh`: systemd Live評価専用Profile
- `init-evidence.sh` / `enter-container.sh --evidence-scope`: Live Gate EvidenceをRUN_ID単位で初期化
- `validate-package.sh`: Repository-owned Shellだけを検査し、`workspace/`生成物を対象外化

## 注意

- 直接`lib.sh`を実行しないでください。各スクリプトからsourceされる共通Libraryです。
- `install-agent-trial-kit.sh`はdeprecated aliasで、Agentを変更しません。
- Walkthrough Run IDは再利用できません。
- 物理媒体書き込み用スクリプトは含まれていません。


## Host Python

```bash
./scripts/verify-host-python.sh
```

Host検証用Pythonは既定で`/usr/bin/python3`へ固定し、`YOCTO_HOST_PYTHON`指定時だけoverrideします。`pyenv`やvenvを使う場合は暗黙切替せず明示してください。
