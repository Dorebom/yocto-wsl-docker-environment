# 06. scripts 完全リファレンス

> 原則: この文書のコマンドは、プロジェクトルート`~/yocto-docker-env`からWSLホスト上で実行します。  
> `scripts/lib.sh`だけは直接実行せず、他のスクリプトからsourceされます。

---

## 1. 早見表

| Script | 目的 | 主な入力 | 主な生成・変更 |
|---|---|---|---|
| `init-directories.sh` | 永続Directoryと`.env`作成 | UID/GID環境変数 | `workspace/`, `cache/`, `artifacts/`, `docker/.env` |
| `verify-host.sh` | Host Preflight | `qemu` / `walkthrough` | 画面出力のみ |
| `clone-poky.sh` | Poky固定取得 | repository lock | `workspace/poky` |
| `clone-meta-openembedded.sh` | meta-openembedded固定取得 | repository lock | `workspace/meta-openembedded` |
| `clone-meta-raspberrypi.sh` | meta-raspberrypi固定取得 | repository lock | `workspace/meta-raspberrypi` |
| `verify-repositories.sh` | Revision／dirty検証 | repository lock | 画面出力のみ |
| `build-container.sh` | 通常Container image build | `NO_CACHE` | Docker image |
| `start-container.sh` | 通常Service起動 | `docker/.env` | `yocto-build` container |
| `verify-container.sh` | Container環境検証 | 起動済みService | 画面出力のみ |
| `enter-container.sh` | 通常Containerへ入る／Evidence Run引継ぎ | 起動済みService, optional `--evidence-scope` | interactive shell |
| `stop-container.sh` | 停止／down | `--down` | Service停止／削除 |
| `init-build-qemu.sh` | qemu Build Directory初期化 | `BUILD_PROFILE`, `BUILD_DIR`, `MACHINE` | Profile別`conf/local.conf` managed block + preflight |
| `init-build-l2a-systemd.sh` | Level 2A systemd Profile初期化 | `BUILD_DIR`, `MACHINE` | `/work/build-l2a-live` |
| `verify-build-profile.sh` | Build Profile実効値検証 | `BUILD_PROFILE`, `BUILD_DIR`, `MACHINE` | PASS/FAIL + 実効値 |
| `add-meta-openembedded-layers.sh` | common Layer登録 | `BUILD_DIR` | `bblayers.conf` |
| `build-qemu.sh` | qemu target BitBake | target, `BUILD_DIR`, `MACHINE` | Profile自動preflight後にdeploy artifacts/log |
| `run-qemu.sh` | QEMU起動 | `BUILD_DIR`,`MACHINE`,`IMAGE` | interactive QEMU |
| `init-build-rpi4.sh` | RPi4 Build Directory初期化 | fixed repositories | `build-rpi4/conf` |
| `build-rpi4.sh` | RPi4 target BitBake | target | deploy artifacts, log |
| `verify-agent-readonly.sh` | Agent互換性を非変更で検証 | Agent path | test output |
| `prepare-walkthrough-run.sh` | Run固有領域作成 | Run ID,教材Dir | `walkthrough/runs/<id>` |
| `build-walkthrough-container.sh` | Operator image build | `NO_CACHE` | Docker image |
| `start-walkthrough-operator.sh` | Operator Service起動 | `.env` Run ID | isolated container |
| `verify-walkthrough-operator.sh` | 隔離状態検証 | 起動済みOperator | test output |
| `enter-walkthrough-operator.sh` | Operator containerへ入る | 起動済みOperator | interactive shell |
| `stop-walkthrough-operator.sh` | Operator停止・削除 | — | container削除 |
| `init-evidence.sh` | Run固有Evidence初期化 | `--scope`, `--run-id`, `--reuse`, `--shell` | `artifacts/evidence/<RUN_ID>` または `/work/evidence/<RUN_ID>` |
| `status.sh` | Fingerprint・Evidence・状態・容量の一覧 | — | 画面出力 |
| `version-fingerprint.sh` | Version / environment identity収集 | `--machine` | Package/Git/Docker/Poky/Profile fingerprint |
| `validate-package.sh` | Repository-owned package静的検証 | Docker任意 | validation output |

---

## 2. 共通・セットアップ

### `scripts/lib.sh`

**目的**  
全Hostスクリプトが使用する共通Libraryです。

提供機能:

- `PROJECT_ROOT`, `DOCKER_DIR`, `REPOSITORY_LOCK`
- deterministic Host Python解決（`YOCTO_HOST_PYTHON` override）
- Build Profile mapping / validation
- Evidence RUN_ID / root初期化
- 色付き`log`／`warn`／`die`
- 必須Command確認
- Repository lock読込
- Docker Compose wrapper
- WSL Linux filesystem配置確認
- Container稼働確認
- Walkthrough Run ID形式確認
- Git revision／dirty検証

**直接実行しません。**

---

### `scripts/init-directories.sh`

**目的**  
永続Directoryを作成し、Host UID/GIDに合わせた`docker/.env`を生成します。

**実行**

```bash
./scripts/init-directories.sh
```

**環境変数**

| 変数 | 既定 | 用途 |
|---|---|---|
| `YOCTO_UID` | 現在ユーザーUID | Container UID |
| `YOCTO_GID` | 現在ユーザーGID | Container GID |
| `FORCE_ENV_REGENERATE` | `0` | `1`で`.env`再生成 |
| `ALLOW_WINDOWS_FS` | `0` | `/mnt/*`配置を明示許可 |
| `YOCTO_IMAGE` | package既定tag | 通常Image名 |
| `YOCTO_OPERATOR_IMAGE` | package既定tag | Operator Image名 |

`docker/.env`にはComposeが実際に参照する値だけを書き込みます。Repository branchの正本は`config/repositories.lock.env`、Container usernameはCompose／Dockerfile側で`yocto`に固定されています。

**生成物**

```text
workspace/
cache/downloads/
cache/sstate-cache/
artifacts/logs/
artifacts/evidence/
artifacts/images/
walkthrough/runs/
docker/.env
```

**注意**

- root UIDのContainer userは拒否します。
- 既存`.env`は`FORCE_ENV_REGENERATE=1`でない限り保持します。Version更新時に旧Image tagが残っている場合は、`FORCE_ENV_REGENERATE=1 ./setup.sh --skip-clone`でmanaged `.env`を再生成します。
- `/mnt/c`配置をoverrideすると性能低下や権限問題が起き得ます。

---

### `scripts/init-evidence.sh`

通常Build／Live Gate用のRun固有Evidenceを共通初期化します。

```bash
./scripts/init-evidence.sh --scope l2a-agt-live
```

主なOption：

- `--scope NAME`: 自動Run IDの用途prefix
- `--run-id ID`: Run IDを明示
- `--root PATH`: Evidence rootを明示override
- `--reuse`: 既存Runを意図的に継続
- `--machine`: `key=value`出力
- `--shell`: Automationが終了status確認後に読み込むための`export`文を出力
- `--exec-shell`: 初期化済み`RUN_ID`/`EVID`をexportした子Bashを開始

既定保存先：

```text
Host      : artifacts/evidence/<RUN_ID>
Container : /work/evidence/<RUN_ID>
```

初期化時にwrite/read/delete probeを実施し、`00_run_environment.env`を生成します。Host実行時は`01_version_fingerprint.env`も生成します。Environment全体は保存せず、secret/tokenを自動収集しません。

既存Run IDは既定でFAILします。同一Runの継続が明確な場合だけ`--reuse`を使います。

通常は`./scripts/enter-container.sh --evidence-scope <scope>`を使うと、Host初期化とContainerへの`RUN_ID`/`EVID=/work/evidence/<RUN_ID>`引継ぎを1コマンドで行えます。すでにContainer内にいる場合は`/opt/yocto-env/scripts/init-evidence.sh --scope <scope> --exec-shell`を使用します。

---

### `scripts/verify-host.sh`

**目的**  
WSLホストのCommand、Docker、容量、メモリ、network、block device可視性を確認します。

**構文**

```bash
./scripts/verify-host.sh [qemu|walkthrough]
```

| Profile | RAM基準 | Disk基準 |
|---|---:|---:|
| `qemu` | 8 GiB | 90 GiB |
| `walkthrough` | 16 GiB | 150 GiB |

**例**

```bash
./scripts/verify-host.sh qemu
./scripts/verify-host.sh walkthrough
```

**確認Command**

```text
docker git realpath lsblk ip getent
```

`lsusb`がなければ警告します。物理USB確認前にHostへ`usbutils`を導入してください。

**判定上の注意**  
容量・メモリ不足は警告として表示されます。Walkthroughの最終開始判断はAssessorが行います。

---

### `setup.sh`

**目的**  
初回構築の統合入口です。

**構文**

```bash
./setup.sh [options]
```

| Option | 内容 |
|---|---|
| `--with-meta-openembedded` | meta-openembeddedを取得しcommon Layerを追加 |
| `--with-rpi4` | meta-openembedded＋meta-raspberrypi＋build-rpi4 |
| `--all-layers` | `--with-rpi4`と同じ |
| `--skip-clone` | Repository取得を省略 |
| `--skip-build` | Docker image buildを省略 |
| `--skip-init-build` | Build Directory初期化を省略 |
| `--no-cache` | Docker layer cacheなしでImage build |
| `--qemu-profile PROFILE` | `qemu-default`または`l2a-systemd`を選択 |
| `-h`, `--help` | Help |

**例**

```bash
./setup.sh
./setup.sh --with-rpi4
./setup.sh --with-meta-openembedded --no-cache
./setup.sh --qemu-profile l2a-systemd
FORCE_ENV_REGENERATE=1 ./setup.sh --skip-clone
```

**Version更新時の環境変数**

`FORCE_ENV_REGENERATE=1`を付けると、現在の`VERSION`に合わせてmanaged `docker/.env`を再生成します。v1.1.6からv1.1.8へ更新し、旧Docker image tagが残っている場合に使用します。

**主な内部呼出し**

```text
init-directories
verify-host
clone-*
verify-repositories
build-container
start-container
verify-container
init-build-*
add-meta-openembedded-layers
```

---

## 3. Repository

### `clone-poky.sh`

**目的**  
Pokyを`config/repositories.lock.env`記載のbranchから取得し、exact commitへdetached checkoutします。

```bash
./scripts/clone-poky.sh
```

**保存先**

```text
workspace/poky
```

既存Repositoryがある場合もfetch後にlocked revisionへcheckoutします。未退避の変更がある状態で使わないでください。

---

### `clone-meta-openembedded.sh`

```bash
./scripts/clone-meta-openembedded.sh
```

保存先:

```text
workspace/meta-openembedded
```

取得後、revision一致とclean treeを検証します。

---

### `clone-meta-raspberrypi.sh`

```bash
./scripts/clone-meta-raspberrypi.sh
```

保存先:

```text
workspace/meta-raspberrypi
```

Raspberry Pi 4 BuildとFull Walkthroughに必要です。

---

### `verify-repositories.sh`

**目的**  
存在するRepositoryのHEADがlockと一致し、working treeがcleanであることを確認します。

```bash
./scripts/verify-repositories.sh
```

**失敗例**

```text
revision mismatch
working tree is dirty
repository missing
```

変更が必要なら別branch／別copyへ退避し、評価用workspaceを正本へ戻してください。

---

## 4. Docker Container

### `build-container.sh`

```bash
./scripts/build-container.sh
```

cacheなし:

```bash
NO_CACHE=1 ./scripts/build-container.sh
```

`docker/compose.yaml`の通常Service Imageをbuildします。

---

### `start-container.sh`

```bash
./scripts/start-container.sh
```

`docker compose up -d`後、Service一覧を表示します。

---

### `verify-container.sh`

```bash
./scripts/verify-container.sh
```

確認項目:

- userが`yocto`かつ非root
- localeが`en_US.UTF-8`
- `/work`, `/work/evidence`, Cache, Artifact mountが書込み可能
- `/cache/sstate` symlink
- `python3`, `git`, `gcc`, `make`, `tar`, `ip`, `lsblk`, `getent`, `bzip2`
- 通常Serviceでsudoが利用可能

---

### `enter-container.sh`

通常entry：

```bash
./scripts/enter-container.sh
```

Live Gate用Evidenceを同時に初期化して入る場合：

```bash
./scripts/enter-container.sh --evidence-scope l2a-agt-live
```

この場合、Hostで`artifacts/evidence/<RUN_ID>`を作成してwrite probeとRun metadata/fingerprintを保存し、Containerへ同じ`RUN_ID`と`EVID=/work/evidence/<RUN_ID>`を引き継ぎます。既存Run継続は`--run-id <id> --reuse`を明示した場合だけ許可します。Containerが停止中なら失敗し、`start-container.sh`を案内します。

---

### `stop-container.sh`

停止のみ:

```bash
./scripts/stop-container.sh
```

ContainerとCompose networkを削除:

```bash
./scripts/stop-container.sh --down
```

bind mountされたHost dataは残ります。

---

### `status.sh`

```bash
./scripts/status.sh
```

表示:

- Version / environment fingerprint（Package Manifest、Git、Docker image、Poky、Build Profile）
- 通常／Walkthrough Service状態
- Repository検証結果
- Workspace／Cache／Artifact／Walkthrough容量

これは一覧確認用であり、厳密なCI判定には個別Verifierを使ってください。

### `version-fingerprint.sh`

```bash
./scripts/version-fingerprint.sh
./scripts/version-fingerprint.sh --machine
```

同一`VERSION`内の修正差分も識別できるよう`MANIFEST.sha256`のSHA-256を含めます。Git checkoutではProject commit/dirty、Docker利用時はimage ID、Poky clone済みならactual revision、既知Build DirectoryではProfile marker/Machine/configured Init Managerを収集します。未取得項目は`unavailable`/`missing`/`not-running`として明示し、情報不足を別Versionと誤認しないようにします。

---

## 5. qemux86-64

### `init-build-qemu.sh`

Build Profileを選択してqemux86-64 Build Directoryを初期化します。既定は`qemu-default`です。Profile templateは`config/`を正本とし、旧managed blockまたは別Profileのmanaged blockを除去してから選択Profileを再描画します。ユーザーがmanaged block外へ追加した設定は保持します。

```bash
# 従来互換
./scripts/init-build-qemu.sh

# Level 2A systemd integration
BUILD_PROFILE=l2a-systemd ./scripts/init-build-qemu.sh
```

環境変数：

```bash
BUILD_PROFILE=qemu-default|l2a-systemd
BUILD_DIR=/work/build-qemu-test
MACHINE=qemux86-64
```

Default Build Directory：

- `qemu-default` → `/work/build-qemu`
- `l2a-systemd` → `/work/build-l2a-live`

初期化後に`verify-build-profile.py`を実行します。`l2a-systemd`では`INIT_MANAGER=systemd`かつ`DISTRO_FEATURES`に`systemd`/`usrmerge`がなければFAILします。

### `init-build-l2a-systemd.sh`

Level 2A用の安全なshortcutです。`BUILD_PROFILE=l2a-systemd`と既定`BUILD_DIR=/work/build-l2a-live`を設定して`init-build-qemu.sh`へ委譲します。

```bash
./scripts/init-build-l2a-systemd.sh
```

### `verify-build-profile.sh`

既存Build Directoryのprofile markerとBitBake実効値を再検証します。

```bash
BUILD_PROFILE=l2a-systemd BUILD_DIR=/work/build-l2a-live \
  ./scripts/verify-build-profile.sh
```

---

### `add-meta-openembedded-layers.sh`

```bash
./scripts/add-meta-openembedded-layers.sh
```

別Build Directory:

```bash
BUILD_DIR=/work/build-qemu-test \
./scripts/add-meta-openembedded-layers.sh
```

登録順:

```text
meta-oe
meta-python
meta-networking
```

すでに登録済みのLayerは再追加しません。

---

### `build-qemu.sh`

**構文**

```bash
./scripts/build-qemu.sh [target]
```

既定Target:

```text
core-image-minimal
```

例:

```bash
./scripts/build-qemu.sh
./scripts/build-qemu.sh core-image-full-cmdline
BUILD_DIR=/work/build-qemu-test ./scripts/build-qemu.sh core-image-minimal
```

ログ:

```text
artifacts/logs/bitbake_<target>_<timestamp>.log
```

BitBakeのexit codeを維持します。

---

### `run-qemu.sh`

```bash
./scripts/run-qemu.sh
```

環境変数:

```bash
BUILD_DIR=/work/build-qemu \
MACHINE=qemux86-64 \
IMAGE=core-image-minimal \
./scripts/run-qemu.sh
```

実行形式:

```text
runqemu <machine> <image> nographic slirp
```

TUN／NET_ADMINを既定で要求しません。

---

## 6. Raspberry Pi 4

### `init-build-rpi4.sh`

**目的**  
`/work/build-rpi4`を初期化し、managed configと必要Layerを登録します。

```bash
./scripts/init-build-rpi4.sh
```

前提:

```text
workspace/poky
workspace/meta-openembedded
workspace/meta-raspberrypi
起動済みyocto-build
```

設定:

```text
MACHINE=raspberrypi4-64
DL_DIR=/cache/downloads
SSTATE_DIR=/cache/sstate-cache
```

`core-image-minimal`のRecipe可視性と実効変数も確認します。

---

### `build-rpi4.sh`

```bash
./scripts/build-rpi4.sh [target]
```

例:

```bash
./scripts/build-rpi4.sh core-image-minimal
```

ログ:

```text
artifacts/logs/bitbake_rpi4_<target>_<timestamp>.log
```

成果物:

```text
workspace/build-rpi4/tmp/deploy/images/raspberrypi4-64/
```

本スクリプトはmicroSDへ書込みません。

---

## 7. Build Operator Agent

### `verify-agent-readonly.sh`

**構文**

```bash
./scripts/verify-agent-readonly.sh [agent-project-path]
```

既定Path:

```text
workspace/yocto_level1_canonical_dual_use
```

例:

```bash
./scripts/verify-agent-readonly.sh
./scripts/verify-agent-readonly.sh \
  ~/yocto-docker-env/workspace/another-agent-copy
```

処理:

1. `agent/src`／`agent/tests`のSHA-256取得
2. Container内でPython構文確認
3. nounset／Scarthgap fallback存在確認
4. `test_yocto_shell.py`と`test_layer_inspector.py`
5. 実行後SHA-256比較

source変更が1件でもあれば失敗します。

---

### `install-agent-trial-kit.sh`

**状態: deprecated**

```bash
./scripts/install-agent-trial-kit.sh
```

現在はファイル追加やpatchを行わず、`verify-agent-readonly.sh`へ委譲します。旧手順との互換名としてのみ残しています。

---

### `verify-agent-trial.sh`

**状態: compatibility alias**

```bash
./scripts/verify-agent-trial.sh
```

`verify-agent-readonly.sh`を呼びます。

---

## 8. Independent Human Walkthrough

### `prepare-walkthrough-run.sh`

**構文**

```bash
./scripts/prepare-walkthrough-run.sh \
  <human-walkthrough-YYYYMMDD-HHMMSS> \
  <operator-materials-dir>
```

例:

```bash
RUN_ID="human-walkthrough-$(date +%Y%m%d-%H%M%S)"
./scripts/prepare-walkthrough-run.sh \
  "${RUN_ID}" \
  ~/walkthrough-operator-materials
```

前提:

- 3 Repositoryが準備済み
- `docker/.env`が存在
- Run IDが未使用
- Operator資料Directoryが存在

生成:

```text
walkthrough/runs/<id>/
├── workspace/build-qemu/conf
├── workspace/build-rpi4/conf
├── operator_materials/
└── evidence/
    ├── 00_baseline
    ├── 01_roles
    ├── 02_environment
    ├── 03_stage_1
    ├── 04_stage_2_3
    ├── 05_stage_4
    ├── 06_stage_5
    ├── 07_findings
    └── 08_decision
```

教材をcopyし、教材Directory基準の相対PathでSHA-256 manifestを生成します。教材が空の場合は空のManifestを生成し、標準入力のhashは記録しません。`docker/.env`の`WALKTHROUGH_RUN_ID`も更新します。

---

### `build-walkthrough-container.sh`

```bash
./scripts/build-walkthrough-container.sh
```

cacheなし:

```bash
NO_CACHE=1 ./scripts/build-walkthrough-container.sh
```

sudoなしのOperator Imageをbuildします。

---

### `start-walkthrough-operator.sh`

```bash
./scripts/start-walkthrough-operator.sh
```

処理:

1. `.env`からRun ID取得
2. Run ID形式確認
3. Run固有Directory存在確認
4. Operator Service起動
5. `verify-walkthrough-operator.sh`自動実行
6. Service状態表示

`not-prepared`や未準備Runでは起動しません。

---

### `verify-walkthrough-operator.sh`

```bash
./scripts/verify-walkthrough-operator.sh
```

確認項目:

- 非root `yocto`
- sudo利用不可
- `NoNewPrivs=1`
- Operator教材のread-only可視性
- Source Repositoryのread-only可視性
- Run Workspace／Evidence／Cacheのwrite可否
- Agent／Verification／Walkthrough controller／Artifactsが見えない

1件でも違反した場合はWalkthroughを続行せず停止してください。

---

### `enter-walkthrough-operator.sh`

```bash
./scripts/enter-walkthrough-operator.sh
```

Operatorが見る主なPath:

```text
/operator/materials
/work
/evidence
```

---

### `stop-walkthrough-operator.sh`

```bash
./scripts/stop-walkthrough-operator.sh
```

Operator Serviceを停止し、Containerを削除します。Run固有Host dataは残ります。

---

---

## 9. 検証

### `verify-host-python.sh`

```bash
./scripts/verify-host-python.sh
```

Host側で使用するPythonをdeterministicに確認します。既定はUbuntu/WSLの`/usr/bin/python3`です。PATHに`pyenv` shimやvenvの`python3`が先に存在しても自動採用せず、差異をWarning表示します。明示的に変更する場合のみ`YOCTO_HOST_PYTHON`を設定します。PyYAMLも**選択された同じInterpreter**でimportできることを確認します。

### `validate-package.sh`

**Host依存Package**

```bash
sudo apt install -y python3 python3-yaml coreutils
```

`validate-package.sh`は`resolve_host_python`で決定したInterpreterを`tests/test_layout.py`とCompose YAML parseの両方に使用します。`apt install python3-yaml`とPATH上の別Pythonが食い違う問題を防ぎます。

`make validate`を入口にする場合は、追加で`make`が必要です。Dockerは任意で、未導入または停止中ならCompose runtime検証だけをskipします。

```bash
./scripts/validate-package.sh
```

確認:

- Repository-owned Shell（`setup.sh` + `scripts/**/*.sh`）の`bash -n`
- `tests/test_layout.py`
- Compose YAML parse
- Dockerがあれば`docker compose config`
- `MANIFEST.sha256`

Dockerがない場合、runtime Compose検証だけをskipし、静的検証は継続します。

---

## 10. よく使う組み合わせ

### qemu初回

```bash
./setup.sh
./scripts/build-qemu.sh core-image-minimal
./scripts/run-qemu.sh
```

### RPi4初回

```bash
./setup.sh --with-rpi4
./scripts/build-rpi4.sh core-image-minimal
```

### 既存環境再開

```bash
./scripts/start-container.sh
./scripts/verify-container.sh
./scripts/status.sh
```

### Agent互換性

```bash
./scripts/start-container.sh
./scripts/verify-agent-readonly.sh
```

### Walkthrough

```bash
RUN_ID="human-walkthrough-$(date +%Y%m%d-%H%M%S)"
./scripts/prepare-walkthrough-run.sh "${RUN_ID}" /path/to/materials
./scripts/build-walkthrough-container.sh
./scripts/start-walkthrough-operator.sh
./scripts/enter-walkthrough-operator.sh
```
