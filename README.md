# WSL2向け Yocto Linux Dockerビルド環境

Windows 11のWSL2上でDockerを使用し、Yocto Project Scarthgapを再現可能にビルドする環境です。

**Version 1.1.6**では、v1.1.5のRuntime互換を維持しながら、GitHub Copilotへ仕様・設計・評価済みKnowledgeを引き継ぐための`copilot-knowledge/`、Repository instruction、Agent instructionを追加しました。


## ドキュメント入口

全体像と読む順番は、最初に次を参照してください。

- [docs/00_MOC.md](docs/00_MOC.md) — 全体構成と目的別ナビゲーション
- [docs/01_QUICKSTART.md](docs/01_QUICKSTART.md) — 初回構築の最短手順
- [docs/02_WORKFLOWS.md](docs/02_WORKFLOWS.md) — qemu／RPi4／Agent／Walkthroughの一連の流れ
- [docs/06_SCRIPTS_REFERENCE.md](docs/06_SCRIPTS_REFERENCE.md) — 全29スクリプトの目的、引数、例、生成物
- [scripts/README.md](scripts/README.md) — scriptsフォルダ内の早見表
- [copilot-knowledge/00_MOC.md](copilot-knowledge/00_MOC.md) — Copilot／後任開発者向けの仕様・設計・評価済みKnowledge

## v1.1.6の要点

- Ubuntu 24.04ベース、非root `yocto`ユーザー固定
- `DL_DIR`、`SSTATE_DIR`、Evidenceの永続化
- Poky、meta-openembedded、meta-raspberrypiをexact commitへ固定
- qemux86-64と`raspberrypi4-64`のBuild Directoryを分離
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

WSL Linux filesystem上へ展開します。`/mnt/c`やOneDrive配下は避けます。

```bash
cd ~
unzip yocto_wsl_docker_environment_scarthgap_v1.1.6_copilot_handoff.zip
cd yocto-docker-env
```

## 2. qemux86-64環境

```bash
./setup.sh
./scripts/build-qemu.sh core-image-minimal
./scripts/run-qemu.sh
```

Evidenceはホスト側の次へ統一して保存されます。

```text
artifacts/evidence/  <->  /work/evidence
```

## 3. Raspberry Pi 4環境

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

## 4. Repository固定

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

## 5. Build Operator Agent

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

## 6. Independent Human Walkthrough

### 6.1 Run準備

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

### 6.2 Operator Image起動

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

## 7. リソース基準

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

## 8. 日常操作

```bash
make status
make start
make stop
make enter
make verify
make build-qemu
make run-qemu
make setup-rpi4
make build-rpi4
make build-walkthrough
make start-walkthrough
make enter-walkthrough
make stop-walkthrough
make validate
```

## 9. 安全境界

- 通常コンテナ：開発・ビルド・Agent Live試験用
- Operatorコンテナ：Independent Walkthrough用
- 物理媒体書き込み：通常ComposeのScope外
- 実microSD書き込み：Windows Raspberry Pi Imager、または別のAuthority付きDeployment Profile
- Operatorコンテナへ`privileged: true`や`/dev:/dev`を追加しない
- Agent、Verification、過去EvidenceをOperatorへmountしない


## 10. GitHub Copilotへの開発引継ぎ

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
