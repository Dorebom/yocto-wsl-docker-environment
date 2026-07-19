# 02. 代表ワークフロー

## 1. 初回セットアップ

```text
パッケージ検証（validate-package）
  ↓
ディレクトリ初期化（init-directories）
  ↓
Host環境確認（verify-host）
  ↓
Repository取得
  ↓
Repository検証（verify-repositories）
  ↓
Container Image作成（build-container）
  ↓
Container起動（start-container）
  ↓
Container検証（verify-container）
  ↓
Build Directory初期化（init-build-qemu / init-build-rpi4）
```

推奨コマンド:

```bash
./scripts/validate-package.sh
./setup.sh                 # qemuのみ
./setup.sh --with-rpi4     # RPi4とWalkthroughを含む
```

## 2. QEMU向けBuildから起動まで

```bash
./scripts/build-qemu.sh core-image-minimal
./scripts/run-qemu.sh
```

内部の流れ:

```text
Host側スクリプト
→ docker compose exec yocto-build
→ set +u
→ oe-init-build-env /work/build-qemu
→ bitbake core-image-minimal
→ artifacts/logsへconsole log保存
→ runqemu qemux86-64 core-image-minimal nographic slirp
```

別Target:

```bash
./scripts/build-qemu.sh core-image-full-cmdline
IMAGE=core-image-full-cmdline ./scripts/run-qemu.sh
```

別Build Directory:

```bash
BUILD_DIR=/work/build-qemu-experiment \
  ./scripts/init-build-qemu.sh

BUILD_DIR=/work/build-qemu-experiment \
  ./scripts/build-qemu.sh core-image-minimal
```

## 3. Level 2A systemd integration Build Profile

```bash
./scripts/init-build-l2a-systemd.sh
BUILD_PROFILE=l2a-systemd BUILD_DIR=/work/build-l2a-live \
  ./scripts/verify-build-profile.sh
```

内部の流れ：

```text
l2a-systemd profile選択
→ /work/build-l2a-liveを独立初期化
→ managed local.confへ INIT_MANAGER = "systemd"
→ bitbake -eで実効値をpreflight
→ INIT_MANAGER=systemd + DISTRO_FEATURES(systemd, usrmerge)を確認
→ Level 2A Layer/Recipe/Image Live Gateへ進む
```

`do_install`成功だけではsystemd UnitのPackage収録を証明できません。Level 2AではProfile確認後にPackage ownership、Image manifest、QEMU runtimeまで評価します。

## 4. Raspberry Pi 4 Build

```bash
./setup.sh --with-rpi4
./scripts/build-rpi4.sh core-image-minimal
```

内部の流れ:

```text
Pokyを固定Revisionへcheckout
+ meta-openembeddedを固定Revisionへcheckout
+ meta-raspberrypiを固定Revisionへcheckout
→ build-rpi4作成
→ MACHINE=raspberrypi4-64
→ Layer登録
→ BitBake
→ deploy/images/raspberrypi4-64
```

Layer構成の確認:

```bash
./scripts/enter-container.sh
set +u
source /work/poky/oe-init-build-env /work/build-rpi4
bitbake-layers show-layers
bitbake -e core-image-minimal | grep '^MACHINE='
```

## 5. Repository更新候補の評価

通常運用ではlockを変更しません。更新する場合は別作業として扱います。

```text
新しいupstream commitを選定
→ repositories.lock.envを変更
→ clean workspaceへclone
→ Repository検証（verify-repositories）
→ qemu regression
→ RPi4 regression
→ Agent read-only regression
→ Walkthrough isolation regression
→ package version更新
→ MANIFEST再生成
```

単に`git pull`して既存workspaceを進めないでください。

## 6. Agentのread-only検証

```bash
./scripts/start-container.sh
./scripts/verify-agent-readonly.sh
```

検証前後で`agent/src`と`agent/tests`のSHA-256を比較します。互換試験が成功してもsourceが変化した場合は失敗です。

Full E2Eの実行:

```bash
./scripts/enter-container.sh --evidence-scope level1-agent-e2e
cd /work/yocto_level1_canonical_dual_use
./create_qemu_full_e2e_request.sh
REQUEST_FILE="$(ls -1t requests/agent-full-e2e-*.yaml | head -1)"
AGENT_E2E_EXECUTION_KIND=LIVE_WSL2_POKY \
python3 run_build_operator_full_e2e.py "${REQUEST_FILE}"
```

Evidenceの保存先:

```text
Container側: /work/evidence/<RUN_ID>
Host側:      artifacts/evidence/<RUN_ID>
```

## 7. Independent Human Walkthrough

```text
Repository準備
→ Operator materials準備
→ unique Run ID作成
→ Run固有Directory作成
→ Operator image build
→ Operator service start
→ isolation verification
→ Operator enter
→ Walkthrough実施
→ stop + Evidence handoff
```

コマンド:

```bash
RUN_ID="human-walkthrough-$(date +%Y%m%d-%H%M%S)"

./scripts/prepare-walkthrough-run.sh \
  "${RUN_ID}" \
  /path/to/operator-materials

./scripts/build-walkthrough-container.sh
./scripts/start-walkthrough-operator.sh
./scripts/verify-walkthrough-operator.sh
./scripts/enter-walkthrough-operator.sh
```

終了:

```bash
./scripts/stop-walkthrough-operator.sh
```

Run固有Evidenceの保存先:

```text
walkthrough/runs/<run-id>/evidence/
```

## 8. 日常保守

```bash
./scripts/status.sh
./scripts/verify-repositories.sh
./scripts/validate-package.sh
```

ログ確認:

```bash
ls -lt artifacts/logs | head
```

容量確認:

```bash
du -sh workspace cache/downloads cache/sstate-cache artifacts walkthrough
```

## 9. 安全な再実行

- 新しい実験は新しいBuild Directoryを使う。
- Failure Injectionは対象Recipeだけを`bitbake -c cleanall`する。
- `DL_DIR`／`SSTATE_DIR`全体を安易に削除しない。
- Walkthroughは必ず新しいRun IDを使う。
- Repositoryがdirtyなら、変更を退避してから正本Revisionへ戻す。
