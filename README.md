# WSL2向け Yocto Linux Dockerビルド環境

Windows 11のWSL2上でDockerを使用し、Yocto Project Scarthgapを再現可能にビルドする環境です。

**Version 1.1.8**は、v1.1.7のRuntime behaviorを維持しつつ、GitHub公開向けに文書正本と履歴を分離し、Contribution／Security policy、CI static validation、公開前検査を追加した構成整理Releaseです。既定の`qemu-default`は従来の`/work/build-qemu`互換を維持し、systemd Live評価は独立した`l2a-systemd` Profileで実施します。


## ドキュメント入口

全体像と読む順番は、最初に次を参照してください。

- [docs/canonical/00_MOC.md](docs/canonical/00_MOC.md) — 全体構成と目的別ナビゲーション
- [docs/canonical/01_QUICKSTART.md](docs/canonical/01_QUICKSTART.md) — 初回構築の最短手順
- [docs/canonical/02_WORKFLOWS.md](docs/canonical/02_WORKFLOWS.md) — qemu／RPi4／Agent／Walkthroughの流れ
- [docs/canonical/11_GITHUB_PUBLICATION.md](docs/canonical/11_GITHUB_PUBLICATION.md) — GitHub公開前確認と推奨設定
- [docs/canonical/12_VALIDATION_REPORT.md](docs/canonical/12_VALIDATION_REPORT.md) — 現行Packageの検証結果
- [docs/history/README.md](docs/history/README.md) — 過去Release・監査・実施履歴
- [scripts/README.md](scripts/README.md) — scriptsフォルダ内の早見表
- [copilot-knowledge/00_MOC.md](copilot-knowledge/00_MOC.md) — Copilot／後任開発者向けKnowledge

## v1.1.8の要点

- Ubuntu 24.04ベース、非root `yocto`ユーザー固定
- `DL_DIR`、`SSTATE_DIR`、Evidenceの永続化
- Poky、meta-openembedded、meta-raspberrypiをexact commitへ固定
- qemux86-64と`raspberrypi4-64`のBuild Directoryを分離
- `qemu-default` / `l2a-systemd` Build Profileを分離し、systemd Live評価の前提を明示
- Host Pythonを`/usr/bin/python3`へdeterministicに固定し、`pyenv`/PATH shimとの食い違いを診断
- Version fingerprintでPackage Manifest / Git / Docker image / Poky / Build Profileの世代差を即時可視化
- Live Gate用Evidenceを`RUN_ID`単位で共通初期化し、Host→Containerへ同一Runを引き継ぎ
- v1.1.7で導入したP2のEvidence初期化共通化を維持
- `docs/canonical`と`docs/history`による現行正本／実施履歴の分離
- GitHub Actionsによる`make validate` static gate
- Contribution／Security／GitHub publication guide
- Build Operator Agentを変更しないread-only互換検証
- Independent Operator専用Compose Profile
- OperatorからAgent、Verification、過去Evidenceを非表示
- Operatorコンテナはsudoなし、read-only root、capability全削除
- Walkthrough基準を16 GiB RAM／150 GiB空き容量へ統一
- GitHub Copilot向け仕様・設計・評価済みKnowledgeと変更規則
- 通常ビルドと物理媒体書き込みを分離

## 1. 配置

Host側のパッケージ静的検証には、`make`、Python 3、PyYAML、`sha256sum`が必要です。

```bash
sudo apt update
sudo apt install -y make python3 python3-yaml coreutils
```

Host側の検証PythonはPATH上の`python3`ではなく、既定でUbuntu/WSLの`/usr/bin/python3`を使用します。`pyenv`やvenvを意図的に使う場合だけ、次のように明示します。

```bash
export YOCTO_HOST_PYTHON="$HOME/.pyenv/versions/3.12.6/bin/python3"
./scripts/verify-host-python.sh
```

`python3-yaml`を`apt`で導入した場合は通常`/usr/bin/python3`側に入るため、既定policyのまま使用してください。

WSL Linux filesystem上へ展開します。`/mnt/c`やOneDrive配下は避けます。

```bash
cd ~
unzip yocto-wsl-docker-environment_v1.1.8_github-public-ready.zip
cd yocto-docker-env
```

## 2. 既存環境からv1.1.8へ更新する場合

既存checkoutを更新する場合、`docker/.env`は既定で保持されるため、旧VersionのImage tagが残ることがあります。現在の`VERSION`に合わせてmanaged `.env`を再生成してからImageを再buildしてください。

```bash
FORCE_ENV_REGENERATE=1 ./setup.sh --skip-clone
```

更新前に`docker/.env`へ独自変更を加えている場合はバックアップしてください。更新後は次でPackage Version、Docker image reference、Poky revision、Build Profileを確認します。

```bash
./scripts/version-fingerprint.sh
./scripts/status.sh
```

`PACKAGE_VERSION=1.1.8`であり、使用するDocker image referenceも`v1.1.8`になっていることを確認してください。

## 3. qemux86-64環境

```bash
./setup.sh
./scripts/build-qemu.sh core-image-minimal
./scripts/run-qemu.sh
```

Evidenceはホスト側の次へ統一して保存されます。

```text
artifacts/evidence/  <->  /work/evidence
```

Live Gateや障害調査を開始する前に、共通Evidence initializerでRunを作成します。

```bash
./scripts/enter-container.sh --evidence-scope l2a-agt-live
```

`enter-container.sh`は初期化済み`RUN_ID`をContainerへ引き継ぎ、Container側では同じRunを`/work/evidence/<RUN_ID>`として`EVID`へ設定します。すでにContainer内にいる場合は次を使用します。

```bash
/opt/yocto-env/scripts/init-evidence.sh --scope l2a-agt-live --exec-shell
```

initializerはRun directory作成、書込みprobe、`00_run_environment.env`、Host実行時の`01_version_fingerprint.env`を共通生成し、既存Run IDの暗黙再利用を拒否します。

## 4. Level 2A systemd Build Profile

systemd serviceのPackage/Image/QEMU評価には、genericな`qemu-default`ではなく`l2a-systemd`を使用します。

```bash
./scripts/init-build-l2a-systemd.sh
BUILD_PROFILE=l2a-systemd BUILD_DIR=/work/build-l2a-live \
  ./scripts/verify-build-profile.sh
```

`l2a-systemd`は`INIT_MANAGER = "systemd"`をmanaged configとして適用し、初期化直後に実効`INIT_MANAGER`と`DISTRO_FEATURES`を検証します。既存のLevel 1用`build-qemu`は変更しません。

Build Profile一覧：

| Profile | Default Build Directory | Init policy | 用途 |
|---|---|---|---|
| `qemu-default` | `/work/build-qemu` | Poky/Distro既定値 | Level 1 / generic QEMU |
| `l2a-systemd` | `/work/build-l2a-live` | `INIT_MANAGER = "systemd"` | Level 2A systemd integration Live Gate |

## 5. Raspberry Pi 4環境

固定済みのmeta-openembeddedとmeta-raspberrypiを含めて準備します。

```bash
./setup.sh --with-rpi4
./scripts/build-rpi4.sh core-image-minimal
```

Build Directory：

```text
workspace/build-rpi4
```

Machine：

```text
raspberrypi4-64
```

生成物は通常、次へ配置されます。

```text
workspace/build-rpi4/tmp/deploy/images/raspberrypi4-64/
```

この環境はイメージ生成までを担当します。通常Composeへ`privileged`やホスト全`/dev`のmountは追加しません。

## 6. Repository固定

固定値は次にあります。

```text
config/repositories.lock.env
```

取得と検証：

```bash
./scripts/clone-poky.sh
./scripts/clone-meta-openembedded.sh
./scripts/clone-meta-raspberrypi.sh
./scripts/verify-repositories.sh
```

既存Repositoryが異なるcommitまたはdirty状態の場合、検証は停止します。lock更新は成果物改訂としてレビューしてください。

## 7. Build Operator Agent

最新のAgent成果物を次へ展開します。

```text
workspace/yocto_level1_canonical_dual_use/
```

互換確認：

```bash
./scripts/verify-agent-readonly.sh
```

旧`install-agent-trial-kit.sh`と`verify-agent-trial.sh`は互換aliasですが、ファイルコピーやソースパッチは行いません。固定Baselineを変更しないためです。

Full E2EはAgent成果物内の正規スクリプトを直接使用します。

```text
create_qemu_full_e2e_request.sh
run_build_operator_full_e2e.py
```

## 8. Independent Human Walkthrough

### 7.1 Run準備

Repositoryを準備します。

```bash
./setup.sh --with-rpi4
```

Operatorへ公開する教材だけを別Directoryへ用意します。Agent、Verification、正解、過去Evidenceは含めません。

```bash
RUN_ID="human-walkthrough-$(date +%Y%m%d-%H%M%S)"

./scripts/prepare-walkthrough-run.sh \
  "${RUN_ID}" \
  /path/to/operator-materials
```

Run IDは再利用できません。

### 7.2 Operator Image起動

```bash
./scripts/build-walkthrough-container.sh
./scripts/start-walkthrough-operator.sh
./scripts/enter-walkthrough-operator.sh
```

隔離確認は起動時に自動実行されます。手動確認：

```bash
./scripts/verify-walkthrough-operator.sh
```

終了：

```bash
./scripts/stop-walkthrough-operator.sh
```

Run固有データ：

```text
walkthrough/runs/<run-id>/
├── workspace/
├── operator_materials/
└── evidence/
```

## 9. リソース基準

| Profile | RAM | 空き容量 |
|---|---:|---:|
| qemu開発 | 8 GiB以上 | 90 GiB以上 |
| Full Walkthrough／RPi4 | 16 GiB以上 | 150 GiB以上 |

確認：

```bash
./scripts/verify-host.sh qemu
./scripts/verify-host.sh walkthrough
```

不足時は警告します。開始可否はWalkthroughのAssessorが判断します。

## 10. 日常操作

```bash
make status
make start
make stop
make enter
make verify
make verify-host-python
make fingerprint
make evidence-init
make build-qemu
make run-qemu
make init-l2a-systemd
make verify-l2a-systemd
make setup-rpi4
make build-rpi4
make build-walkthrough
make start-walkthrough
make enter-walkthrough
make stop-walkthrough
make validate
```

## 11. 安全境界

- 通常コンテナ：開発・ビルド・Agent Live試験用
- Operatorコンテナ：Independent Walkthrough用
- 物理媒体書き込み：通常ComposeのScope外
- 実microSD書き込み：Windows Raspberry Pi Imager、または別のAuthority付きDeployment Profile
- Operatorコンテナへ`privileged: true`や`/dev:/dev`を追加しない
- Agent、Verification、過去EvidenceをOperatorへmountしない


## 12. GitHub Copilotへの開発引継ぎ

Copilot／coding agentは次を入口として使用します。

```text
.github/copilot-instructions.md
AGENTS.md
copilot-knowledge/00_MOC.md
```

`copilot-knowledge/`には、仕様、Architecture、Design Decision、Build／Test手順、現行評価境界、変更時のAcceptance、既知制約、Task Templateを集約しています。

## Support policy

This project is provided on a best-effort basis.

Validated environment:

- Windows 11
- WSL2
- Ubuntu 24.04
- Docker Compose
- Yocto Project Scarthgap
- qemux86-64

The Raspberry Pi 4 and Independent Human Walkthrough workflows include static
validation and may require environment-specific adjustments for hardware,
corporate proxy, VPN, antivirus, and filesystem configurations.

## Trademark notice

This project is an independent community project and is not affiliated with or
endorsed by the Yocto Project, the Linux Foundation, Raspberry Pi Ltd.,
Canonical, or Docker, Inc. Product and project names are trademarks of their
respective owners.

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for
details. Third-party components remain under their respective licenses; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
