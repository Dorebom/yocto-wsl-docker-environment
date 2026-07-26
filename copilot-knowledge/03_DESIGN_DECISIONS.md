# 03. Design Decisions

以下は現行設計で維持すべき主要Decisionです。変更する場合は、Task内で理由、影響、代替案、Validationを明示してください。

| ID | Status | Decision | Rationale / Consequence |
|---|---|---|---|
| DD-001 | Accepted | ProjectはWSL Linux filesystemへ置く | `/mnt/c`等のI/O、permission、symlink問題を避ける |
| DD-002 | Accepted | Container user名は`yocto`固定、UID/GIDはHostへ合わせる | Build生成物の所有権不整合を避け、root Buildを禁止する |
| DD-003 | Accepted | Yocto関連Repositoryはexact commit SHAで固定する | Branch先端の変化からBuild baselineを保護する |
| DD-004 | Accepted | `DL_DIR`と`SSTATE_DIR`をHost永続化する | 再downloadと再Build costを抑える |
| DD-005 | Accepted | qemuとRPi4でBuild Directoryを分離する | MACHINE／Layer／Artifact混在を避ける |
| DD-006 | Accepted | managed `local.conf`は`config/`を正本とする | Script内の設定重複と更新漏れを防ぐ |
| DD-007 | Accepted | 現行Package Versionの正本は`VERSION`のみ | README、Image tag、Validation表記の世代分散を防ぐ |
| DD-008 | Accepted | `.env`にはComposeで有効な値だけを置く | 編集しても効かない設定を排除する |
| DD-009 | Accepted | `yocto-build`とWalkthrough Operatorを別Serviceにする | 開発権限と独立評価権限を分離する |
| DD-010 | Accepted | Walkthrough OperatorへAgent／Verification／過去Evidenceをmountしない | 評価時の答え・先入観・Evidence混入を防ぐ |
| DD-011 | Accepted | Walkthrough Sourceはread-only、Run IDはimmutable | Source改変とRun上書きを防ぐ |
| DD-012 | Accepted | 物理媒体書込みを通常ComposeのScope外にする | 誤device書込みと過剰権限を避ける |
| DD-013 | Accepted | `oe-init-build-env` source時だけnounsetを解除する | Yocto init script内の未定義環境変数参照による停止を防ぐ |
| DD-014 | Accepted | Agent互換検証はread-onlyで行う | 外部成果物を暗黙修正せず、互換性の実態を評価する |
| DD-015 | Accepted | 現行評価と過去Reportを区別する | 歴史的PASSを現行Packageの実行結果と誤認しない |
| DD-016 | Accepted | Copilot向け詳細Knowledgeを`copilot-knowledge/`へ集約する | Instruction fileを短く保ち、仕様・設計・評価を追跡可能にする |
| DD-017 | Accepted | qemux86-64のBuild Profileを`qemu-default`と`l2a-systemd`へ分離する | systemd Recipeの存在とBuild環境のsystemd有効化を混同せず、Level 1 baselineを汚染せずにLevel 2A Live Gateを再現する |
| DD-018 | Accepted | 通常Live GateのEvidence初期化をRun ID単位で共通化する | 未定義`EVID`、保存先権限不良、異なる試行のEvidence混在、環境identity欠落を実行前に防ぐ |

## Decision Change Rule

Decisionを変更する場合は、最低限以下を更新します。

1. 本DocumentのStatus／Decision
2. 対応する`docs/`
3. 実装およびTest
4. `CHANGELOG.md`
5. `docs/canonical/12_VALIDATION_REPORT.md`
6. `VERSION`
7. `MANIFEST.sha256`


## Host Python Interpreter Policy

Host-side validation must not execute an arbitrary `python3` selected only by PATH. On Ubuntu/WSL, the default interpreter is `/usr/bin/python3`, which is the interpreter targeted by apt packages such as `python3-yaml`. `YOCTO_HOST_PYTHON` is the only supported explicit override. Container-side Python remains container-owned and is not forced through this Host policy.
