# 08. Independent Human Walkthrough用Operator Profile

> ナビゲーション: [MOC](00_MOC.md) / [Quick Start](01_QUICKSTART.md) / [Workflows](02_WORKFLOWS.md) / [Scripts](06_SCRIPTS_REFERENCE.md) / [Troubleshooting](09_TROUBLESHOOTING.md)


## 目的

このProfileは、Independent OperatorがAgent実装、検証期待値、過去の回答、過去Evidenceを閲覧できないようにするためのものです。

## 前提条件

- 固定RevisionのPoky、meta-openembedded、meta-raspberrypi
- RAM 16 GiB以上
- 空きDisk 150 GiB以上
- Operator専用教材Directory
- 一意なRun ID
- 選任済みのOperator、Observer、Assessor、Environment Steward

## Run準備

```bash
RUN_ID="human-walkthrough-$(date +%Y%m%d-%H%M%S)"
./scripts/prepare-walkthrough-run.sh "${RUN_ID}" /path/to/operator-materials
```

準備処理では、教材をlinkではなくcopyし、教材Directoryからの相対PathでSHA-256 Manifestを作成します。教材が空ならManifestも空になります。さらにFresh WorkspaceとRun専用Evidence Treeを初期化します。

## 起動と隔離検証

```bash
./scripts/build-walkthrough-container.sh
./scripts/start-walkthrough-operator.sh
```

次の状態が検出された場合、隔離検証は失敗します。

- rootユーザーでの実行
- passwordless sudoが利用可能
- no-new-privilegesが未設定
- Source Repositoryが書き込み可能
- Agent、Verification、Walkthrough Controller、過去Artifactが見える
- Run Workspace、Evidence、Cacheへ必要な書き込みができない

## Operator Containerへ入る

```bash
./scripts/enter-walkthrough-operator.sh
```

Operatorから参照できる教材:

```text
/operator/materials
```

Operatorが記録するEvidence:

```text
/evidence
```

## 停止

```bash
./scripts/stop-walkthrough-operator.sh
```

Run IDは再利用してはいけません。修正後の再評価では、新しいBaseline RevisionとFresh Runを使用します。
