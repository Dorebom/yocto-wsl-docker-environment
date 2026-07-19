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

## `tee: /01_show-layers.log: Permission denied`になる

`$EVID`が未初期化のまま`tee "$EVID/01_show-layers.log"`を実行すると、`EVID=""`が`/01_show-layers.log`へ展開され、root filesystem直下への書込みで失敗します。手動で`export EVID=...`を作るのではなく、共通initializerを使用してください。

Hostから開始する場合：

```bash
./scripts/enter-container.sh --evidence-scope l2a-agt-live
```

すでにContainer内にいる場合：

```bash
/opt/yocto-env/scripts/init-evidence.sh --scope l2a-agt-live --exec-shell
```

確認：

```bash
printf 'RUN_ID=%s\nEVID=%s\n' "$RUN_ID" "$EVID"
test -d "$EVID" && test -w "$EVID"
```

initializer自身がwrite/read/delete probeを行うため、PASS後にLive Gateへ進みます。既存Run IDを暗黙再利用せず、継続が必要な場合だけ`--reuse`を明示します。

## systemd ServiceがRecipeにあるのにPackageへ入らない

症状：

- `SYSTEMD_SERVICE:<pkg>`は`bitbake -e`で確認できる
- `do_install`はSucceededする
- `do_package_qa`もSucceededする
- しかし`oe-pkgdata-util list-pkg-files`や`${D}`に`.service`が存在しない

まずBuild Profileを確認します。

```bash
BUILD_PROFILE=l2a-systemd BUILD_DIR=/work/build-l2a-live \
  ./scripts/verify-build-profile.sh
```

Level 2Aのsystemd integration評価では`qemu-default`を流用せず、次で専用Build Directoryを初期化します。

```bash
./scripts/init-build-l2a-systemd.sh
```

`l2a-systemd`は`INIT_MANAGER = "systemd"`を適用し、実効`INIT_MANAGER=systemd`と`DISTRO_FEATURES`内の`systemd`/`usrmerge`をpreflightします。systemdがDistro Featureとして無効なBuild環境では、Recipeの`do_install`にUnit install処理があってもsystemd classの後処理でUnit Directoryが残らない場合があります。

`do_install: Succeeded`や`do_package_qa: Succeeded`だけをsystemd統合の合格根拠にしないでください。次まで確認します。

1. Build Profile実効値
2. `${D}`のUnit存在
3. `oe-pkgdata-util`によるPackage ownership
4. Image Manifest
5. QEMU上の`systemctl`と非root Runtime

## USB関連Tool

`lsblk`、`ip`、`getent`はHost事前確認で必須です。`lsusb`にはHost側の`usbutils`パッケージが必要で、物理USB Deviceを評価する前に使用します。物理媒体への書き込みは通常ComposeのScope外です。
