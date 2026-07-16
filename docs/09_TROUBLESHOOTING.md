# 09. トラブルシューティング

> ナビゲーション: [MOC](00_MOC.md) / [Quick Start](01_QUICKSTART.md) / [Workflows](02_WORKFLOWS.md) / [Scripts](06_SCRIPTS_REFERENCE.md) / [Troubleshooting](09_TROUBLESHOOTING.md)


## Repository Revisionが一致しない

```bash
./scripts/verify-repositories.sh
```

Repositoryがdirtyな場合は、必要な変更を別の場所へ退避してからWorking Treeを復元し、固定Revisionのcloneスクリプトを再実行します。Lockファイルを暗黙に更新してはいけません。

## Raspberry Pi 4用Layerが見つからない

```bash
./scripts/clone-meta-openembedded.sh
./scripts/clone-meta-raspberrypi.sh
./scripts/init-build-rpi4.sh
```

## Operator Containerを起動できない

`docker/.env`の`WALKTHROUGH_RUN_ID`を確認し、Run準備が完了していることを確認します。

```bash
grep WALKTHROUGH_RUN_ID docker/.env
find walkthrough/runs -maxdepth 2 -type d
```

回避策として`not-prepared` Runを作成してはいけません。

## Operator隔離検証が失敗する

直ちに停止してください。Agent、Verification、過去Evidence、sudo、または書き込み可能なSource Repositoryが見える状態でWalkthroughを続行してはいけません。

```bash
./scripts/stop-walkthrough-operator.sh
```

Compose定義またはRun準備を修正し、新しいRun IDで再実行します。

## Agent read-only検証で変更が検出される

固定済みAgent Baselineを復元してください。互換性VerifierがSourceを変更することは許可されません。

## Evidence保存先

通常ビルドサービス:

```text
/work/evidence -> host artifacts/evidence
```

Operatorサービス:

```text
/evidence -> host walkthrough/runs/<run-id>/evidence
```

## USB関連Tool

`lsblk`、`ip`、`getent`はHost事前確認で必須です。`lsusb`にはHost側の`usbutils`パッケージが必要で、物理USB Deviceを評価する前に使用します。物理媒体への書き込みは通常ComposeのScope外です。
