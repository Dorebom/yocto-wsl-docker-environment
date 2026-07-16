# 05. Validated Baseline

## 1. Current Baseline

| Item | Value |
|---|---|
| Package Version | `1.1.6` |
| Yocto series | `scarthgap` |
| Normal Machine | `qemux86-64` |
| Raspberry Pi Machine | `raspberrypi4-64` |
| Container base | `ubuntu:24.04` |
| Normal service | `yocto-build` |
| Walkthrough service | `yocto-walkthrough-operator` |
| License | MIT |

Repository revisionの値は`config/repositories.lock.env`を直接参照してください。本文へSHAを複製しません。

## 2. Current Package Static Validation

v1.1.6のPackage静的Validationで次を実行し、PASSを確認しました。

- Required layout
- Shell syntax
- Python invariant/layout validation
- Compose YAML parsing
- Repository lock format
- Version／Knowledge index同期
- Copilot instruction set presence
- qemux86-64 managed config source
- effective `.env` keys only
- Walkthrough relative／empty Manifest behavior
- Walkthrough Operator isolation policy
- Documentation numbering、MOC、local links
- Package Manifest verification

正式な結果はRepository rootの`VALIDATION_REPORT.md`を正本とします。

## 3. Current Package Runtime Validation Boundary

v1.1.6追加はKnowledge／Instruction／Validation拡張であり、意図的なRuntime behavior変更はありません。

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
