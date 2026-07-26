# 07. Known Limitations and Open Items

以下は現行仕様の既知制約です。Taskで明示されない限り、暗黙に解消済みと扱わないでください。

| ID | Status | Item | Impact / Note |
|---|---|---|---|
| KL-001 | OPEN_ITEM | `ubuntu:24.04` base tagとapt package versionは完全固定されていない | Containerを含むbit-for-bit再現ではない |
| KL-002 | OPEN_ITEM | Walkthrough Operatorは共有Download／SSTATE Cacheへwrite可能 | Warm cache高速化とRun間分離のtrade-offがある |
| KL-003 | OPEN_ITEM | Fixed `container_name`を使用 | 同一Host上の複数checkout同時起動に制約がある |
| KL-004 | OPEN_ITEM | Repository検証は主にcommit／dirty状態を対象 | Remote URLの厳密一致は別途強化余地がある |
| KL-005 | OPEN_ITEM | GitHub Actions等のCI定義を含まない | Validationは利用者／Agentが実行する必要がある |
| KL-006 | DESIGN_CONSTRAINT | 物理媒体書込みは通常Compose外 | Deploymentは別Authority付きWorkflowが必要 |
| KL-007 | NOT_EXECUTED | Package生成環境ではDocker／BitBake／QEMU／Hardware testを実行できない場合がある | `docs/canonical/12_VALIDATION_REPORT.md`で境界を明記する |
| KL-008 | OPEN_ITEM | KVM exampleはHost group mapping等の追加調整が必要な場合がある | 環境依存でQEMU accelerationが使えないことがある |
| KL-009 | OPEN_ITEM | Build target文字列を一部Log file名へ利用する | 非標準target名ではsanitize強化余地がある |
| KL-010 | OPEN_ITEM | Historical reportがRepository rootに残る | 現行正本との混同を避ける必要がある |
| KL-011 | NOT_EXECUTED | `l2a-systemd` Build Profileの実Docker/BitBake Live再認定はPackage生成環境では未実行 | WSL実環境で`verify-build-profile.sh`→Recipe/Image/QEMU Gateを実行して閉じる |
| KL-012 | DESIGN_CONSTRAINT | Version fingerprintのBuild Profile情報は`local.conf`のconfigured stateをread-only収集する | 実効BitBake値の合否は`verify-build-profile.sh`で別途検証する |

## Open Item Handling

Open Itemへ対応する場合は、単にCodeを変更するのではなく、次を明示してください。

- 解消対象ID
- 現状のRisk
- 採用案と非採用案
- Compatibility impact
- Migration
- Validation evidence
- Decision／Document更新
