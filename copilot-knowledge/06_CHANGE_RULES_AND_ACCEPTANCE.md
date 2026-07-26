# 06. Change Rules and Acceptance

## 1. Before Editing

1. `copilot-knowledge/00_MOC.md`を読む
2. Task対象の仕様とDesign Decisionを特定する
3. 変更対象Fileと関連Testを列挙する
4. 現行`VERSION`と`docs/canonical/12_VALIDATION_REPORT.md`を確認する
5. Runtime変更かDocumentation／Tooling変更かを区別する

## 2. Mandatory Invariants

- `yocto`以外のContainer userを導入しない
- UID/GID 0を許容しない
- Repository lockをTask外で更新しない
- `config/local.conf.managed`と`config/local.conf.rpi4.managed`を設定正本として扱う
- qemuとRPi4のBuild Directoryを混在させない
- `oe-init-build-env`を`set -u`有効のままsourceしない
- 通常Composeへ`privileged: true`、`/dev:/dev`、Docker socketを追加しない
- Walkthrough OperatorへAgent、Verification、通常Artifactsをmountしない
- Agent read-only検証でAgent sourceを書き換えない
- 実行していないValidationをPASSと書かない
- Secret、token、private keyを追加しない
- 通常Live GateのEvidenceは`init-evidence.sh`でRun単位に初期化し、未定義`EVID`や異なるRunのEvidence混在を許容しない

## 3. Coding Rules

### Shell

- `#!/usr/bin/env bash`
- `set -euo pipefail`
- Variableをquoteする
- 共通処理は`scripts/lib.sh`を利用する
- Error messageはstderrへ出す
- CLI互換性を壊す場合はusage、docs、testを同時更新する
- Host側のsingle-quoted `bash -lc` payload内へsingle quoteを入れない

### Configuration

- 同じ値の正本を複数作らない
- `.env`にはComposeから参照されるKeyのみを置く
- Version文字列をScriptへhard-codeせず`VERSION`から読む
- Repository SHAをDocumentへ複製せずlock fileへ集約する

### Documentation

- 説明Contextは日本語を基本とする
- Command、Path、Identifier、Yocto／Docker固有語を無理に翻訳しない
- `docs/*.md`は2桁番号File名と同じ番号のH1を持つ
- 現行仕様と履歴Reportを明確に区別する

## 4. Required Update Set

Package内容を変更した場合は、影響に応じて次を更新します。

- Code／Configuration／Document
- Test
- `VERSION`
- `CHANGELOG.md`
- `docs/canonical/12_VALIDATION_REPORT.md`
- `copilot-knowledge/`の該当File
- `MANIFEST.sha256`

Runtime behaviorを変更しない小規模な誤字修正でも、配布ZIPを更新するならVersionとManifestの整合を確認してください。

## 5. Definition of Done

- Task要求が満たされている
- 設計Invariantが維持されている
- 追加／変更BehaviorにTestがある
- `make validate`がPASSする
- Dockerが必要な変更では該当Live validationを実行、または未実行理由を記録する
- Broken local Markdown linkがない
- `MANIFEST.sha256`が現行内容と一致する
- Diffに不要なgenerated file、cache、secretがない

## Environment Identity Acceptance

環境差異が原因候補となる変更・障害では、`ENVIRONMENT_FINGERPRINT_SHA256`だけでなく、その構成key/valueも保存してください。Fingerprint SHAだけが一致しない場合は、Package Manifest、Git、Docker image、Poky、Build Profileのどの項目が異なるかを比較してから原因を判断します。
