# 00. Copilot開発引継ぎナレッジ — MOC

> 対象Package Version: **1.1.8**  
> 対象Repository: WSL2向け Yocto Linux Dockerビルド／テスト環境  
> 主対象: GitHub Copilot Chat、coding agent、code review、および後任開発者

## 1. このフォルダの目的

このフォルダは、初見の開発エージェントが探索のやり直しや設計意図の推測をせず、次を理解してから変更できるようにするための引継ぎKnowledge Baseです。

- 何を実現するRepositoryか
- 何が仕様上の必須条件か
- どの境界を壊してはいけないか
- どの構成と設定が正本か
- 何が現行版で静的評価済みか
- 何が未実行・既知制約か
- 変更後にどの検証を通すべきか

## 2. 読む順番

1. [01_SCOPE_AND_REQUIREMENTS.md](01_SCOPE_AND_REQUIREMENTS.md)
2. [02_ARCHITECTURE_AND_DATAFLOW.md](02_ARCHITECTURE_AND_DATAFLOW.md)
3. [03_DESIGN_DECISIONS.md](03_DESIGN_DECISIONS.md)
4. [04_BUILD_TEST_AND_OPERATIONS.md](04_BUILD_TEST_AND_OPERATIONS.md)
5. [05_VALIDATED_BASELINE.md](05_VALIDATED_BASELINE.md)
6. [06_CHANGE_RULES_AND_ACCEPTANCE.md](06_CHANGE_RULES_AND_ACCEPTANCE.md)
7. [07_KNOWN_LIMITATIONS_AND_OPEN_ITEMS.md](07_KNOWN_LIMITATIONS_AND_OPEN_ITEMS.md)
8. [08_TASK_HANDOFF_TEMPLATE.md](08_TASK_HANDOFF_TEMPLATE.md)

Machine-readable indexは[knowledge-index.yaml](knowledge-index.yaml)です。

## 3. 情報の優先順位

矛盾がある場合は、次の順で判断します。

1. 実際のCode、Compose、Configuration、Test
2. `VERSION`
3. `config/repositories.lock.env`
4. `config/local.conf*.managed`
5. 現行`docs/canonical/12_VALIDATION_REPORT.md`
6. この`copilot-knowledge/`
7. `docs/`の操作・設計Document
8. 過去VersionのImplementation／Documentation Report

過去Reportは履歴です。現行仕様の正本として扱わないでください。

## 4. 状態ラベル

| ラベル | 意味 |
|---|---|
| `DESIGN_CONSTRAINT` | 意図的に維持する設計境界 |
| `STATIC_VALIDATED` | Package静的検証で確認済み |
| `LIVE_VALIDATED` | Docker／BitBake／QEMU等を実環境で確認済み |
| `NOT_EXECUTED` | 現行Package作成環境では未実行 |
| `OUT_OF_SCOPE` | 本Repositoryで実施しない |
| `OPEN_ITEM` | 既知だが未対応の改善候補 |

## 5. Copilot向け入口

- Repository-wide instruction: `/.github/copilot-instructions.md`
- Agent instruction: `/AGENTS.md`
- Path-specific instruction: `/.github/instructions/*.instructions.md`

これらは短い実行規則を保持し、詳細な根拠は本フォルダへ委譲します。
