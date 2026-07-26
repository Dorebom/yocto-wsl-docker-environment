# 01. クイックスタート

この文書は、v1.1.8をWSL2へ展開して最初のBitBakeを実行するまでの最短手順です。全体像は[00_MOC.md](00_MOC.md)、各スクリプトの詳細は[06_SCRIPTS_REFERENCE.md](06_SCRIPTS_REFERENCE.md)を参照してください。

## 1. 前提

- Windows 11
- WSL2 Ubuntu
- Docker DesktopまたはWSL内Docker Engine
- Git
- `make`（`make validate`を使用する場合）
- Python 3とPyYAML（Ubuntu package: `python3`, `python3-yaml`）
- GNU coreutils（`sha256sum`）
- qemu開発: RAM 8 GiB以上、空き90 GiB以上
- RPi4／Full Walkthrough: RAM 16 GiB以上、空き150 GiB以上

プロジェクトはWSL Linux filesystemへ置きます。

```bash
cd ~
unzip yocto_wsl_docker_environment_scarthgap_v1.1.8_copilot_handoff.zip
cd yocto-docker-env
```

`/mnt/c`配下へ展開した場合、I/O性能と権限整合性の問題が起きやすいため、セットアップは原則停止します。

## 2. パッケージ検証

Ubuntu／WSL側の検証依存Packageを準備します。

```bash
sudo apt update
sudo apt install -y make python3 python3-yaml coreutils
```

Host Pythonはdeterministicに選択されます。既定は`/usr/bin/python3`で、PATH上の`pyenv` shimは自動採用しません。まず確認します。

```bash
./scripts/verify-host-python.sh
```

期待例：

```text
Host Python selected: /usr/bin/python3 (Python 3.12.x)
Host PyYAML: 6.x
Host Python verification: PASS
```

意図的に別Interpreterを使う場合だけ`YOCTO_HOST_PYTHON`を設定してください。そのInterpreter自身にPyYAMLが必要です。

```bash
export YOCTO_HOST_PYTHON="$HOME/.pyenv/versions/3.12.6/bin/python3"
./scripts/verify-host-python.sh
```

検証はどちらの入口でも同じです。

```bash
make validate
# または
./scripts/validate-package.sh
```

期待する末尾:

```text
Package validation: PASS
```


## 3. v1.1.6から更新する場合

既存の`docker/.env`は保護のため自動上書きされません。v1.1.6のImage tagを引き継がないよう、現在の`VERSION`からmanaged `.env`を再生成してsetupしてください。

```bash
FORCE_ENV_REGENERATE=1 ./setup.sh --skip-clone
```

更新後は次で世代を確認します。

```bash
./scripts/version-fingerprint.sh
./scripts/status.sh
```

`PACKAGE_VERSION=1.1.8`と、使用するDocker image referenceの`v1.1.8`を確認してください。

## 4. Level 2A systemd Live評価用Build Profile

通常の`./setup.sh`は`qemu-default`を使用し、`/work/build-qemu`を維持します。systemd service統合を評価する場合は別Build Directoryを使用します。

```bash
./scripts/init-build-l2a-systemd.sh
BUILD_PROFILE=l2a-systemd BUILD_DIR=/work/build-l2a-live \
  ./scripts/verify-build-profile.sh
```

一括setup時に選択する場合：

```bash
./setup.sh --qemu-profile l2a-systemd
```

`l2a-systemd`では`INIT_MANAGER = "systemd"`を適用し、`INIT_MANAGER=systemd`、`DISTRO_FEATURES`内の`systemd`/`usrmerge`を初期化直後に検証します。Level 1の`build-qemu`を流用しないでください。

## 5. qemux86-64最短手順

```bash
./setup.sh
./scripts/build-qemu.sh core-image-minimal
./scripts/run-qemu.sh
```

`setup.sh`は次を順に実行します。

1. 永続Directoryと`docker/.env`を準備
2. Host側の事前確認
3. Pokyをlocked revisionへ取得
4. Repository状態を検証
5. Docker imageをbuild
6. `yocto-build`を起動
7. Containerを検証
8. `/work/build-qemu`を初期化

QEMU終了は、ゲスト上で`poweroff`するか、runqemuの終了キーを使用します。

## 6. Raspberry Pi 4最短手順

```bash
./setup.sh --with-rpi4
./scripts/build-rpi4.sh core-image-minimal
```

成果物の確認:

```bash
find workspace/build-rpi4/tmp/deploy/images/raspberrypi4-64 \
  -maxdepth 1 -type f -o -type l
```

本環境はWIC生成までを担当します。microSD書き込みはWindows Raspberry Pi ImagerまたはAuthority付き専用Deployment環境で行います。

## 7. コンテナ操作

```bash
./scripts/start-container.sh
./scripts/enter-container.sh
```

プロンプト例:

```text
yocto@yocto-build:/work$
```

終了:

```bash
exit
./scripts/stop-container.sh
```

コンテナを削除してCompose networkも片付ける場合:

```bash
./scripts/stop-container.sh --down
```

Hostの`workspace/`、`cache/`、`artifacts/`は残ります。

## 8. 状態確認

```bash
./scripts/status.sh
```

確認内容:

- Version / environment fingerprint（Package、Git、Docker image、Poky、Build Profile）
- Compose service状態
- Repository lock整合性
- 最新Evidence Run
- Workspace、download、sstate、Artifact、Walkthroughの使用量

## 9. meta-openembeddedを後から追加

初回に`./setup.sh`だけを実行した後で追加する場合:

```bash
./scripts/clone-meta-openembedded.sh
./scripts/add-meta-openembedded-layers.sh
```

Layerは以下の順序で登録されます。

```text
meta-oe
meta-python
meta-networking
```

## 10. Build Operator Agent

Agent成果物を次へ展開します。

```text
workspace/yocto_level1_canonical_dual_use/
```

read-only互換検証:

```bash
./scripts/verify-agent-readonly.sh
```

この処理はAgent sourceを変更しません。

## 11. Independent Walkthroughの入口

```bash
./setup.sh --with-rpi4

RUN_ID="human-walkthrough-$(date +%Y%m%d-%H%M%S)"
./scripts/prepare-walkthrough-run.sh \
  "${RUN_ID}" \
  /path/to/operator-materials

./scripts/build-walkthrough-container.sh
./scripts/start-walkthrough-operator.sh
./scripts/enter-walkthrough-operator.sh
```

Run IDは再利用禁止です。詳細は[08_WALKTHROUGH_OPERATOR.md](08_WALKTHROUGH_OPERATOR.md)を参照してください。

## 12. よく使う環境変数

```bash
# qemuのBuild Directory変更
BUILD_DIR=/work/build-qemu-test ./scripts/init-build-qemu.sh

# qemu Machine変更
MACHINE=qemux86-64 ./scripts/init-build-qemu.sh

# Docker build cacheを使わない
NO_CACHE=1 ./scripts/build-container.sh

# docker/.envを再生成
FORCE_ENV_REGENERATE=1 ./scripts/init-directories.sh
```

通常は既定値を使用してください。Walkthrough中のRepository lock overrideは禁止です。

## 13. GitHub Copilotで開発を引き継ぐ

Repositoryを開いたCopilotは、`.github/copilot-instructions.md`と`AGENTS.md`を入口として使用します。仕様・設計・評価済みKnowledgeの正規入口は次です。

```text
copilot-knowledge/00_MOC.md
```

変更前にTask対象のDesign DecisionとValidation boundaryを確認してください。
