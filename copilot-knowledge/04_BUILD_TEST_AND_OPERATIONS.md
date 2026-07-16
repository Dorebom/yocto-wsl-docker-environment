# 04. Build, Test, and Operations

## 1. 最初に実行する静的検証

```bash
sudo apt update
sudo apt install -y make python3 python3-yaml coreutils
make validate
```

`make validate`は次を確認します。

- Shell syntax
- Python layout/invariant tests
- Compose YAML parse
- Dockerが利用可能なら`docker compose config`
- `MANIFEST.sha256`

## 2. qemux86-64 Setup and Build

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

## 3. Raspberry Pi 4 Setup and Build

```bash
./setup.sh --with-rpi4
./scripts/build-rpi4.sh core-image-minimal
```

成果物の標準位置:

```text
workspace/build-rpi4/tmp/deploy/images/raspberrypi4-64/
```

## 4. Build Operator Agent

```bash
./scripts/verify-agent-readonly.sh
```

前提:

```text
workspace/yocto_level1_canonical_dual_use/
```

検証処理はAgent sourceを変更してはいけません。

## 5. Independent Walkthrough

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

## 6. Change Validation Matrix

| Change Area | Minimum Validation |
|---|---|
| Markdown only | `make validate` |
| Shell script | `make validate` + affected script help/dry path |
| `config/local.conf*.managed` | `make validate` + Build Directory migration/init test |
| Compose／Dockerfile | `make validate` + `docker compose config` + image build + `verify-container.sh` |
| Repository lock | `make validate` + clone + `verify-repositories.sh` + affected BitBake |
| qemu workflow | above + qemu BitBake + `run-qemu.sh` boot |
| RPi4 workflow | above + RPi4 BitBake + deploy artifact inspection |
| Walkthrough isolation | above + prepare/start/`verify-walkthrough-operator.sh` |
| Agent integration | above + `verify-agent-readonly.sh` + required Agent E2E |

## 7. Evidence Rule

実行していないTestをPASSと記載しないでください。結果は次のいずれかで明示します。

- PASS: 実行し期待結果を確認
- FAIL: 実行し失敗
- SKIPPED: 条件不足で意図的に未実行
- NOT EXECUTED: 今回は未実行

Console出力、生成Artifact、Version、Repository SHA、実行Commandを可能な範囲でEvidenceへ残します。
