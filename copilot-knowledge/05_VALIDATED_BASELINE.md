# 05. Validated Baseline

## 1. Current Baseline

| Item | Value |
|---|---|
| Package Version | `1.1.8` |
| Yocto series | `scarthgap` |
| Normal Machine | `qemux86-64` |
| QEMU Build Profiles | `qemu-default`, `l2a-systemd` |
| Raspberry Pi Machine | `raspberrypi4-64` |
| Container base | `ubuntu:24.04` |
| Normal service | `yocto-build` |
| Walkthrough service | `yocto-walkthrough-operator` |
| License | MIT |

Repository revisionの値は`config/repositories.lock.env`を直接参照してください。本文へSHAを複製しません。

## 2. Current Package Static Validation

v1.1.8のPackage静的Validationで次を実行し、PASSを確認しました。

- Required layout
- Shell syntax
- Python invariant/layout validation
- Compose YAML parsing
- Repository lock format
- Version／Knowledge index同期
- Copilot instruction set presence
- qemux86-64 Build Profile source／legacy migration／profile switch regression
- `l2a-systemd` effective preflight positive/negative regression
- effective `.env` keys only
- Walkthrough relative／empty Manifest behavior
- Walkthrough Operator isolation policy
- Documentation numbering、MOC、local links
- Package Manifest verification
- Version / environment fingerprintのmachine-readable key、Manifest hash、Poky pin同期
- Evidence initializerのRUN_ID isolation、write probe、secret non-capture、Host/Container path mapping

正式な結果は`docs/canonical/12_VALIDATION_REPORT.md`を正本とします。

## 3. Current Package Runtime Validation Boundary

現行Package v1.1.8は、Validator Scope分離、Build Profile導入、Host Python deterministic化、Version fingerprint、Evidence初期化共通化を正式Release内容として含みます。既定`qemu-default`は従来の`/work/build-qemu`挙動を維持し、追加`l2a-systemd`のみ`INIT_MANAGER = "systemd"`を明示します。Package生成環境ではBuild Profileの静的・mocked preflight regressionまでを実行し、実Docker/BitBake Live再認定は別途必要です。

Package生成環境でDocker daemon、network clone、BitBake cache、QEMU runtime、Raspberry Pi hardware、physical mediaが利用できない場合、次を現行版の新規PASSとして主張してはいけません。

- Docker image build
- Container startup
- Repository clone
- BitBake build
- QEMU boot
- Raspberry Pi image generation／boot
- Live Walkthrough execution
- Physical media write/read-back

過去VersionのReportは履歴Evidenceですが、現行Packageの再実行結果ではありません。

## 4. Acceptance Interpretation

静的Validation PASSは、Package構造、設計Invariant、Document link、Configuration relationshipが整合していることを示します。Yocto Build成功やHardware動作を数学的に含意するものではありません。
## 5. Version / Environment Fingerprint

`./scripts/version-fingerprint.sh`を環境識別のread-only entrypointとします。最低限、次を同時に記録します。

- `PACKAGE_VERSION`
- `PACKAGE_MANIFEST_SHA256`（同じVersion番号内の修正差分識別）
- Project Git commit / dirty（Git checkout時）
- Docker image reference / image ID / running container image ID（取得可能時）
- Poky expected / actual revision / dirty
- `qemu-default` / `l2a-systemd` Build Profile marker / Machine / configured Init Manager
- `ENVIRONMENT_FINGERPRINT_SHA256`

Version番号だけを根拠に「同じ環境」と判断してはいけません。Live Gate、障害解析、handoffではfingerprintをEvidenceに含めます。

