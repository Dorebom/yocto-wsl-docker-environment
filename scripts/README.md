# scripts Directory Guide

このDirectoryには、WSLホスト側から実行する操作スクリプトが入っています。原則として、`scripts/*.sh`は**コンテナ内ではなくWSLホスト上**で実行します。

全スクリプトの詳細は[`../docs/06_SCRIPTS_REFERENCE.md`](../docs/06_SCRIPTS_REFERENCE.md)を参照してください。

## 検証用Host依存Package

```bash
sudo apt install -y make python3 python3-yaml coreutils
```

## 最初に使うもの

```bash
../setup.sh
./validate-package.sh
./status.sh
```

## 分類

| 分類 | スクリプト |
|---|---|
| 共通基盤 | `lib.sh`, `init-directories.sh`, `verify-host.sh`, `validate-package.sh` |
| Repository | `clone-poky.sh`, `clone-meta-openembedded.sh`, `clone-meta-raspberrypi.sh`, `verify-repositories.sh` |
| Container | `build-container.sh`, `start-container.sh`, `verify-container.sh`, `enter-container.sh`, `stop-container.sh`, `status.sh` |
| QEMU | `init-build-qemu.sh`, `build-qemu.sh`, `run-qemu.sh`, `add-meta-openembedded-layers.sh` |
| Raspberry Pi 4 | `init-build-rpi4.sh`, `build-rpi4.sh` |
| Agent | `verify-agent-readonly.sh`, `install-agent-trial-kit.sh`, `verify-agent-trial.sh` |
| Walkthrough | `prepare-walkthrough-run.sh`, `build-walkthrough-container.sh`, `start-walkthrough-operator.sh`, `verify-walkthrough-operator.sh`, `enter-walkthrough-operator.sh`, `stop-walkthrough-operator.sh` |

## 実行例

```bash
# qemu
./init-directories.sh
./clone-poky.sh
./build-container.sh
./start-container.sh
./init-build-qemu.sh
./build-qemu.sh core-image-minimal
./run-qemu.sh

# RPi4
./clone-meta-openembedded.sh
./clone-meta-raspberrypi.sh
./init-build-rpi4.sh
./build-rpi4.sh core-image-minimal
```

## 注意

- 直接`lib.sh`を実行しないでください。各スクリプトからsourceされる共通Libraryです。
- `install-agent-trial-kit.sh`はdeprecated aliasで、Agentを変更しません。
- Walkthrough Run IDは再利用できません。
- 物理媒体書き込み用スクリプトは含まれていません。
