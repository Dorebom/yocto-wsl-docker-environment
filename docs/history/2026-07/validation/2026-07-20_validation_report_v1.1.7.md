# Validation Report — v1.1.7

## Package validation

| Check | Result |
|---|---|
| required layout | PASS |
| shell syntax (repository-owned `setup.sh` + `scripts/*.sh` only) | PASS |
| Validator Scope regression (`workspace/`, `cache/`, `artifacts/`, `walkthrough/runs/` excluded) | PASS |
| Python layout validation | PASS |
| Compose YAML parsing | PASS |
| exact repository lock format | PASS |
| qemux86-64 `oe-init-build-env` nounset regression | PASS |
| QEMU `nographic slirp` regression | PASS |
| Raspberry Pi 4 workflow presence | PASS |
| Agent read-only integration policy | PASS |
| Walkthrough operator isolation policy | PASS |
| qemux86-64 Build Profile source / legacy-block migration / profile switch regression | PASS |
| `l2a-systemd` effective INIT_MANAGER/DISTRO_FEATURES preflight regression | PASS |
| effective `.env` keys only | PASS |
| Walkthrough relative/empty Manifest behavior | PASS |
| Deterministic Host Python selection / PATH-pyenv shim regression / PyYAML same-interpreter preflight | PASS |
| Evidence initializer RUN_ID isolation / write probe / secret non-capture / shell export regression | PASS |
| Copilot handoff knowledge required set | PASS |
| Copilot knowledge index and `VERSION` synchronization | PASS |
| repository／agent／path-specific instruction validation | PASS |
| documentation MOC navigation | PASS |
| all scripts documented | PASS |
| local Markdown links | PASS |
| Package Manifest | PASS after regeneration |

## v1.1.7 P0 Validator Scope fix

`validate-package.sh`と`tests/test_layout.py`のShell検証対象をRepository-owned sourceへ限定した。Yoctoの`workspace/build-*/tmp/work/`に展開されたupstream/generated `*.sh`は、Bashでない場合や実行権限を持たない場合があるためRepository package validationの対象外とする。

Regressionでは、`setup.sh`と`scripts/`だけがallowlistへ入ること、`workspace/`、`cache/`、`artifacts/`、`walkthrough/runs/`がscopeへ混入しないこと、およびRepository-owned Shell 30本の`bash -n`がPASSすることを確認した。これはRuntime/Yocto成果物の妥当性を検証しないという意味ではなく、それらはBitBake、Package QA、Live Gate等の専用Validationで評価する責務分離である。

## v1.1.7 P0 Build Profile introduction

`qemu-default`と`l2a-systemd`を分離した。`qemu-default`は既存`/work/build-qemu`とPoky/Distro既定init policyを維持し、`l2a-systemd`は独立`/work/build-l2a-live`へ`INIT_MANAGER = "systemd"`を適用する。Profile描画Regressionではlegacy block→qemu-default→l2a-systemd→qemu-defaultの切替でmanaged設定が残留せず、managed block外のユーザー設定が保持されることを確認した。

`verify-build-profile.py`はmocked `bitbake -e`でpositive/negativeを検証し、`l2a-systemd`で`INIT_MANAGER=systemd`、`DISTRO_FEATURES`に`systemd`と`usrmerge`が揃う場合のみPASSすることを確認した。実Docker/BitBake Live環境での再実行はPackage生成環境の外部依存であり、本Reportでは新規Live PASSを主張しない。

## v1.1.7 P1 Host Python determinism

Host側Python selectionを`resolve_host_python`へ集約した。Ubuntu/WSLでは`/usr/bin/python3`を既定とし、PATH上の`pyenv` shimやvenvを暗黙採用しない。明示overrideは`YOCTO_HOST_PYTHON`だけを使用する。`verify-host-python.sh`と`verify-host.sh`は、選択Interpreter、Version、PATH Pythonとの差異、同一InterpreterでのPyYAML importを診断する。

RegressionではPATH先頭に失敗するfake `python3` shimを配置しても`/usr/bin/python3`が選択されること、`YOCTO_HOST_PYTHON`指定時は指定Interpreterが使用されPyYAMLまで検証されること、`test_layout.py`の子Pythonも`sys.executable`を継承することを確認した。Container内部のPythonはContainer imageで固定されるため本policyの対象外である。

Package生成環境では`/usr/bin/python3`にPyYAMLが存在せず、`/opt/pyvenv/bin/python`にはPyYAML 6.0.3が存在したため、full package validationは`YOCTO_HOST_PYTHON=/opt/pyvenv/bin/python`を明示して実行した。overrideなしでは`/usr/bin/python3`が選択され、PyYAML不足をInterpreter path付きで明示FAILするnegative pathも確認した。この結果をUbuntu/WSL実機での`/usr/bin/python3` + `python3-yaml` Live PASSとしては扱わない。

## v1.1.7 qualification

This package is v1.1.7. It formally includes the Validator Scope fix, Build Profile separation, deterministic Host Python selection, Version fingerprint, and common Evidence initialization introduced during P0/P1/P2 maintenance. The default `qemu-default` path preserves the existing `/work/build-qemu` behavior, while `l2a-systemd` intentionally uses a separate `/work/build-l2a-live` systemd verification path. Static and mocked regression validation was extended and re-run for this release.

The package-generation environment does not provide the user's Docker daemon, network clone state, BitBake cache, QEMU runtime, Raspberry Pi hardware, or physical media. Therefore this report does not claim newly executed PASS results for Docker image build, repository clone, BitBake build, QEMU boot, Raspberry Pi image generation, live Walkthrough execution, or physical-media operations.

Historical implementation and documentation reports remain in the repository as records of the version in which those changes were introduced. The current package version is defined only by `VERSION`.

## P1 Version Fingerprint Validation

- `version-fingerprint.sh --machine` required keys: PASS
- `PACKAGE_VERSION` / `MANIFEST.sha256` digest consistency: PASS
- Poky expected revision / repository lock consistency: PASS
- Docker unavailable / Poky missing / Build Directory missing graceful states: PASS
- `status.sh` fingerprint integration: PASS

Docker image ID、running container image ID、actual Poky revisionは、Package生成環境で該当runtimeが存在する場合のみ取得されます。未取得状態をLive PASSとして扱いません。

## P2 Evidence Initialization Validation

通常Live Gate用Evidence初期化を`scripts/init-evidence.sh`へ共通化した。Regressionでは明示Run IDでの新規作成、`00_run_environment.env`とHost Version fingerprint生成、`.latest-run`更新、同一Run IDの暗黙再利用FAIL、`--reuse`での明示継続、path traversal形式Run ID拒否、write/read/delete probe、`--shell` export生成を確認した。

Environment全体はEvidenceへdumpしない。Regression用secret sentinelをProcess environmentへ設定してもRun Evidenceへ記録されないことを確認した。Host→Containerの同一Run引継ぎは`enter-container.sh`へ実装したが、本Package生成環境ではDocker daemonが無いためinteractive ContainerへのLive propagation PASSは新規主張しない。
