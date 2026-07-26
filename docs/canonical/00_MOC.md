# 00. Yocto WSL2 Docker環境 — MOC

> 対象バージョン: **1.1.8**  
> 対象: Windows 11 + WSL2 + Docker Desktop / Docker Engine + Yocto Project Scarthgap

このMOC（Map of Contents）は、本パッケージの入口です。初回構築、日常ビルド、Raspberry Pi 4、Build Operator Agent、Independent Human Walkthrough、Evidence、トラブルシューティングの関係を俯瞰できます。

---

## 1. 全体像

```text
Windows 11
└─ WSL2 Ubuntu（Linux filesystem上に配置）
   └─ ~/yocto-docker-env/
      ├─ setup.sh                       初回セットアップの統合入口
      ├─ docker/                        Image／Compose定義
      ├─ scripts/                       操作スクリプト群
      ├─ config/                        Repository lock／managed local.conf
      ├─ workspace/                     Source・Build Directory・Agent成果物
      ├─ cache/                         DL_DIR／SSTATE_DIR
      ├─ artifacts/                     ログ・Evidence・イメージ保管
      ├─ walkthrough/runs/<run-id>/     独立WalkthroughのRun固有領域
      ├─ docs/canonical/                現行の設計・操作・保守正本
      ├─ docs/history/                  実施過程・旧Release・検証履歴
      ├─ copilot-knowledge/             Copilot向け仕様・設計・評価Knowledge
      └─ .github/                       Copilot Repository／Path instruction
```

通常の開発は`yocto-build`、独立Walkthroughは隔離された`yocto-walkthrough-operator`を使用します。物理媒体書き込みは通常ComposeのScope外です。

---

## 2. 最初に読む順番

### 初めて利用する場合

1. [クイックスタート](01_QUICKSTART.md)
2. [代表ワークフロー](02_WORKFLOWS.md)
3. [scripts完全リファレンス](06_SCRIPTS_REFERENCE.md)
4. [アーキテクチャ](04_ARCHITECTURE.md)
5. [トラブルシューティング](09_TROUBLESHOOTING.md)

### 目的別

| 目的 | 最初に読む文書 | 主なコマンド |
|---|---|---|
| qemux86-64をビルド | [クイックスタート](01_QUICKSTART.md#5-qemux86-64最短手順) | `./setup.sh` |
| QEMUで起動 | [代表ワークフロー](02_WORKFLOWS.md#2-qemu-build--boot) | `./scripts/run-qemu.sh` |
| Raspberry Pi 4をビルド | [代表ワークフロー](02_WORKFLOWS.md#3-raspberry-pi-4-build) | `./setup.sh --with-rpi4` |
| Repositoryを固定管理 | [Repository Lock](05_REPOSITORY_LOCK.md) | `./scripts/verify-repositories.sh` |
| Agent互換性確認 | [Build Operator Agent](07_BUILD_OPERATOR_AGENT_TRIAL.md) | `./scripts/verify-agent-readonly.sh` |
| 独立Walkthrough | [Walkthrough Operator](08_WALKTHROUGH_OPERATOR.md) | `./scripts/prepare-walkthrough-run.sh` |
| Version・環境識別／容量・状態確認 | [運用・データ管理](03_OPERATIONS_AND_DATA.md) | `./scripts/status.sh` / `./scripts/version-fingerprint.sh` |
| エラー調査 | [トラブルシューティング](09_TROUBLESHOOTING.md) | 症状別 |
| 各スクリプトの引数確認 | [scripts完全リファレンス](06_SCRIPTS_REFERENCE.md) | — |
| GitHub公開準備 | [GitHub Publication Guide](11_GITHUB_PUBLICATION.md) | `make validate` |
| Copilotへ開発引継ぎ | [Copilot Knowledge MOC](../../copilot-knowledge/00_MOC.md) | `make validate` |

---

## 3. サービスと責務

### `yocto-build`

用途:

- qemux86-64 / Raspberry Pi 4のビルド
- QEMU起動
- Build Operator Agent Full E2E
- FR-LIVE-001〜004
- Repository・Layer・Artifact調査

特徴:

- `/work`へ開発Workspace全体をmount
- sudo利用可
- `/work/evidence`をホスト`artifacts/evidence`へ永続化
- Source／Build Directoryへ書込み可

### `yocto-walkthrough-operator`

用途:

- Independent Human Walkthrough

特徴:

- sudoなし
- read-only root filesystem
- capability全削除
- Agent／Verification／過去Evidenceを非mount
- Source repositoryはread-only
- Run固有WorkspaceとEvidenceのみ書込み可能

### 物理媒体書き込み

通常Composeでは実施しません。

```text
Build containerでWIC生成
→ Authority確認
→ Windows Raspberry Pi Imager または専用Deployment Host
→ Read-back／Boot Evidence
```

`privileged: true`や`/dev:/dev`を通常サービスへ追加しないでください。

---

## 4. ライフサイクル

```text
展開
  ↓
Host Preflight
  ↓
Repositoryをcloneし、固定Revisionをcheckout
  ↓
Docker Imageをbuild
  ↓
Container start + verification
  ↓
Build Directory初期化
  ↓
BitBakeでbuild
  ↓
Artifact／Evidence確認
  ↓
QEMUまたは実機工程
  ↓
状態確認・停止・保守
```

統合入口は`setup.sh`です。内部では複数の`scripts/*.sh`を安全な順序で呼び出します。

---

## 5. ディレクトリと永続性

| Host側 | Container側 | 内容 | 削除影響 |
|---|---|---|---|
| `workspace/` | `/work` | Source、Build Directory、Agent | Build状態・Sourceを失う |
| `cache/downloads/` | `/cache/downloads` | `DL_DIR` | 再downloadが必要 |
| `cache/sstate-cache/` | `/cache/sstate-cache` | `SSTATE_DIR` | 再ビルド時間増大 |
| `artifacts/logs/` | `/artifacts/logs`相当 | BitBakeログ | 調査Evidenceを失う |
| `artifacts/evidence/` | `/work/evidence` | Agent／Live Evidence | Gate根拠を失う |
| `walkthrough/runs/<id>/` | `/work`, `/evidence` | Walkthrough Run固有データ | Run再現不可 |

詳細は[運用・データ管理](03_OPERATIONS_AND_DATA.md)を参照してください。

---

## 6. 代表コマンド

```bash
# qemux86-64の初回構築
./setup.sh

# Raspberry Pi 4対応を含む初回構築
./setup.sh --with-rpi4

# 日常ビルド
./scripts/build-qemu.sh core-image-minimal
./scripts/build-rpi4.sh core-image-minimal

# Live Gate用Evidenceを初期化してContainerへ入る
./scripts/enter-container.sh --evidence-scope l2a-agt-live

# QEMU起動
./scripts/run-qemu.sh

# 状態確認
./scripts/status.sh

# パッケージ検証
./scripts/validate-package.sh
```

Makeも利用できます。

```bash
make setup
make setup-rpi4
make build-qemu
make build-rpi4
make run-qemu
make status
make validate
```

---

## 7. 安全上の重要事項

- プロジェクトはWSLのLinux filesystemへ置く。`/mnt/c`、OneDrive配下は避ける。
- Repository lockを変更せず、勝手にbranch先端へ更新しない。
- `cache/downloads`や`sstate-cache`の全削除を障害対応の第一選択にしない。
- `oe-init-build-env`をsourceする前に`set +u`を使用する。
- Walkthrough Run IDは再利用しない。
- OperatorコンテナでAgent／Verificationが見えた場合は即時停止する。
- 物理媒体はdevice pathだけでなくModel、Serial、Sizeを確認する。
- 通常Composeへblock device全体をmountしない。

---

## 8. ドキュメント一覧

| 文書 | 内容 |
|---|---|
| [01_QUICKSTART.md](01_QUICKSTART.md) | 初回セットアップと最短操作 |
| [02_WORKFLOWS.md](02_WORKFLOWS.md) | 目的別の一連の流れ |
| [03_OPERATIONS_AND_DATA.md](03_OPERATIONS_AND_DATA.md) | 状態、容量、Evidence、停止・更新 |
| [06_SCRIPTS_REFERENCE.md](06_SCRIPTS_REFERENCE.md) | 全スクリプトの詳細リファレンス |
| [04_ARCHITECTURE.md](04_ARCHITECTURE.md) | Service、mount、隔離境界 |
| [05_REPOSITORY_LOCK.md](05_REPOSITORY_LOCK.md) | exact revision固定の方針 |
| [07_BUILD_OPERATOR_AGENT_TRIAL.md](07_BUILD_OPERATOR_AGENT_TRIAL.md) | Agent read-only検証とFull E2E |
| [08_WALKTHROUGH_OPERATOR.md](08_WALKTHROUGH_OPERATOR.md) | 独立Operator環境 |
| [09_TROUBLESHOOTING.md](09_TROUBLESHOOTING.md) | 症状別の調査方法 |
| [10_PROJECT_STATUS.md](10_PROJECT_STATUS.md) | 現行Baselineと公開境界 |
| [11_GITHUB_PUBLICATION.md](11_GITHUB_PUBLICATION.md) | GitHub公開手順とRepository設定 |
| [12_VALIDATION_REPORT.md](12_VALIDATION_REPORT.md) | 現行Packageの検証結果 |
| [../history/README.md](../history/README.md) | 旧監査・Release・実施過程の記録 |
| [../../copilot-knowledge/00_MOC.md](../../copilot-knowledge/00_MOC.md) | Copilot／後任開発者向けの仕様・設計・評価済みKnowledge |

---

## 9. 変更時の最低検証

```bash
./scripts/validate-package.sh
./scripts/verify-repositories.sh
./scripts/verify-host.sh qemu
```

Dockerが利用可能な環境では、さらに以下を実施します。

```bash
./scripts/start-container.sh
./scripts/verify-container.sh
```

RPi4またはWalkthroughを変更した場合:

```bash
./scripts/verify-host.sh walkthrough
./scripts/init-build-rpi4.sh
./scripts/verify-walkthrough-operator.sh
```
