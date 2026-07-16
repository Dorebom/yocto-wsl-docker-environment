# 03. 運用・データ管理

## 1. HostとContainerの保存境界

### 通常ビルド

```text
Host workspace/          <-> /work
Host cache/downloads/    <-> /cache/downloads
Host cache/sstate-cache/ <-> /cache/sstate-cache
Host artifacts/          <-> /artifacts
Host artifacts/evidence/ <-> /work/evidence
```

### Walkthrough Operator環境

```text
Host walkthrough/runs/<id>/workspace           <-> /work
Host workspace/poky                            <-> /work/poky:ro
Host workspace/meta-openembedded               <-> /work/meta-openembedded:ro
Host workspace/meta-raspberrypi                <-> /work/meta-raspberrypi:ro
Host walkthrough/runs/<id>/operator_materials  <-> /operator/materials:ro
Host walkthrough/runs/<id>/evidence            <-> /evidence
```

## 2. 状態確認

```bash
./scripts/status.sh
```

このスクリプトはエラーがあっても全体表示を継続し、次を出します。

- 通常ServiceとWalkthrough Serviceの状態
- Repository revision／dirty状態
- 主要Directoryの使用量

厳密な合否判定には個別Verifierを使います。

```bash
./scripts/verify-host.sh qemu
./scripts/verify-container.sh
./scripts/verify-repositories.sh
```

## 3. ログ

BitBakeログはHost側へ保存されます。

```text
artifacts/logs/bitbake_<target>_<timestamp>.log
artifacts/logs/bitbake_rpi4_<target>_<timestamp>.log
```

最新ログ:

```bash
ls -1t artifacts/logs/*.log | head
```

## 4. Cache管理

### DL_DIR

```text
cache/downloads/
```

Source archive、Git mirror、download markerを保持します。

### SSTATE_DIR

```text
cache/sstate-cache/
```

過去Taskの共有成果物を保持します。Build Directoryを作り直しても再利用されます。

### 削除判断

```text
特定Recipe不具合
→ bitbake -c clean <recipe>
→ 必要なら cleansstate
→ Fetchも含め完全に再試験するときだけ cleanall
```

全Cache削除は、破損が実証された場合に限定してください。

## 5. Build Directory

既定:

```text
workspace/build-qemu
workspace/build-rpi4
```

実験や比較では別Directoryを使います。

```bash
BUILD_DIR=/work/build-qemu-test ./scripts/init-build-qemu.sh
BUILD_DIR=/work/build-qemu-test ./scripts/build-qemu.sh core-image-minimal
```

Build Directoryを削除しても、Sourceと共有Cacheは残ります。

## 6. Evidence

通常Service:

```text
artifacts/evidence/
```

Walkthrough環境:

```text
walkthrough/runs/<run-id>/evidence/
```

Evidenceを成果物へ統合する前に、少なくとも以下を記録します。

- Request／Run ID
- 実行時刻
- Source revision
- Build Directory
- Machine／Target
- command return code
- Artifact path／size／SHA-256
- log path
- Gate decision

## 7. 停止と削除

一時停止:

```bash
./scripts/stop-container.sh
```

Service containerとnetworkを削除:

```bash
./scripts/stop-container.sh --down
```

Walkthrough Operatorのみ削除:

```bash
./scripts/stop-walkthrough-operator.sh
```

いずれもbind mountされたHost dataは削除しません。

## 8. バックアップ

最低限のバックアップ対象:

```text
config/repositories.lock.env
workspace内の自作Layer／Recipe
artifacts/evidence
walkthrough/runs
重要なBitBakeログ
```

`cache/`は再生成可能ですが、初回Build時間を短縮したい場合は保持します。

## 9. 更新

パッケージ更新時は、既存Directoryへ無条件上書きする前に以下を退避します。

```bash
cp docker/.env ~/backup-docker.env
cp -a config ~/backup-config
```

SourceとBuild Directoryは通常そのまま利用できますが、Repository lock変更時は`verify-repositories.sh`で差異を確認してください。
