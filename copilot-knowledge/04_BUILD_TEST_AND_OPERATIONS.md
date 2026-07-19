# 04. Build, Test, and Operations

## 1. 最初に実行する静的検証

```bash
sudo apt update
sudo apt install -y make python3 python3-yaml coreutils
./scripts/verify-host-python.sh
make validate
```

Host validation Pythonは既定で`/usr/bin/python3`を使用する。PATH上の`pyenv`/venv `python3`は暗黙採用しない。別Interpreterが必要な場合のみ`YOCTO_HOST_PYTHON=/absolute/path/to/python3`を明示し、そのInterpreter自身でPyYAMLをimportできること。Container-side PythonにはこのHost policyを適用しない。

`make validate`は次を確認します。

- Shell syntax
- Python layout/invariant tests
- Compose YAML parse
- Dockerが利用可能なら`docker compose config`
- `MANIFEST.sha256`

## 2. Evidence Run Initialization

通常のLive Gate／障害調査は、最初に共通initializerでRun固有Evidenceを作成する。

```bash
./scripts/init-evidence.sh --scope l2a-agt-live
```

Invariant:

- `RUN_ID`ごとにDirectoryを分離し、既存Runを暗黙再利用しない
- 保存先write/read/delete probeがPASSしてから本処理へ進む
- Hostでは`artifacts/evidence/<RUN_ID>`、通常Containerでは同じRunを`/work/evidence/<RUN_ID>`として扱う
- `00_run_environment.env`はallowlistされた最小Contextだけを保存し、Environment全体やsecretをdumpしない
- Host初期化時は`01_version_fingerprint.env`を保存する

Host初期化後の`enter-container.sh`は同じRun IDをContainerへ引き継ぐ。

## 3. qemux86-64 Setup and Build

```bash
./setup.sh
./scripts/build-qemu.sh core-image-minimal
./scripts/run-qemu.sh
```

個別確認:

```bash
./scripts/verify-host.sh qemu
./scripts/verify-repositories.sh
./scripts/start-container.sh
./scripts/verify-container.sh
```


## 4. Level 2A systemd Build Profile

```bash
./scripts/init-build-l2a-systemd.sh
BUILD_PROFILE=l2a-systemd BUILD_DIR=/work/build-l2a-live \
  ./scripts/verify-build-profile.sh
```

`l2a-systemd`は`INIT_MANAGER = "systemd"`をmanaged configとして適用する。初期化時および`build-qemu.sh`の本Build直前に、Profile marker、`MACHINE`、`INIT_MANAGER`、`DISTRO_FEATURES`を検証する。`systemd`/`usrmerge`が実効Featureにない状態でLevel 2A systemd Live Gateへ進めてはいけない。

`qemu-default`と`l2a-systemd`はBuild Directoryを共有しないことを原則とする。

## 5. Raspberry Pi 4 Setup and Build

```bash
./setup.sh --with-rpi4
./scripts/build-rpi4.sh core-image-minimal
```

成果物の標準位置:

```text
workspace/build-rpi4/tmp/deploy/images/raspberrypi4-64/
```

## 6. Build Operator Agent

```bash
./scripts/verify-agent-readonly.sh
```

前提:

```text
workspace/yocto_level1_canonical_dual_use/
```

検証処理はAgent sourceを変更してはいけません。

## 7. Independent Walkthrough

```bash
./setup.sh --with-rpi4
RUN_ID="human-walkthrough-$(date +%Y%m%d-%H%M%S)"
./scripts/prepare-walkthrough-run.sh "${RUN_ID}" /path/to/operator-materials
./scripts/build-walkthrough-container.sh
./scripts/start-walkthrough-operator.sh
./scripts/verify-walkthrough-operator.sh
./scripts/enter-walkthrough-operator.sh
```

終了:

```bash
./scripts/stop-walkthrough-operator.sh
```

## 8. Change Validation Matrix

| Change Area | Minimum Validation |
|---|---|
| Markdown only | `make validate` |
| Shell script | `make validate` + affected script help/dry path |
| `config/local.conf*.managed` / Build Profile | `make validate` + Profile switch regression + live `verify-build-profile.sh` + affected BitBake |
| Compose／Dockerfile | `make validate` + `docker compose config` + image build + `verify-container.sh` |
| Repository lock | `make validate` + clone + `verify-repositories.sh` + affected BitBake |
| qemu workflow | above + qemu BitBake + `run-qemu.sh` boot |
| RPi4 workflow | above + RPi4 BitBake + deploy artifact inspection |
| Walkthrough isolation | above + prepare/start/`verify-walkthrough-operator.sh` |
| Agent integration | above + `verify-agent-readonly.sh` + required Agent E2E |

## 9. Evidence Rule

実行していないTestをPASSと記載しないでください。結果は次のいずれかで明示します。

- PASS: 実行し期待結果を確認
- FAIL: 実行し失敗
- SKIPPED: 条件不足で意図的に未実行
- NOT EXECUTED: 今回は未実行

Console出力、生成Artifact、Version、Repository SHA、実行Commandを可能な範囲でEvidenceへ残します。

## Environment Identity Evidence

Live Build、障害解析、handoffの開始時には次を記録します。

```bash
./scripts/version-fingerprint.sh --machine
```

`VERSION`だけでは同一環境を証明できません。少なくとも`PACKAGE_MANIFEST_SHA256`、Project Git state、Docker image identity、Poky expected/actual revision、Build Profile stateをEvidenceとして比較してください。`status.sh`も同じfingerprintを先頭に表示します。
