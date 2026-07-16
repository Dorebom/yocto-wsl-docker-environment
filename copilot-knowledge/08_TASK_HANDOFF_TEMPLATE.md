# 08. Task Handoff Template

CopilotへIssue／Taskを渡す際は、次のTemplateを使用してください。

```markdown
# Task: <短い名称>

## Objective
<達成したい状態>

## Background
<発生理由、利用Scenario、現象>

## In Scope
- <変更対象>

## Out of Scope
- <今回変更しない対象>

## Canonical References
- `copilot-knowledge/<関連文書>`
- `<関連Code／Config／Test>`

## Constraints
- <維持するDesign Decision ID>
- <互換性、安全境界、Version条件>

## Expected Changes
- <File／Behavior単位>

## Acceptance Criteria
- [ ] <観測可能な条件>
- [ ] `make validate` PASS
- [ ] <必要なLive test>
- [ ] `MANIFEST.sha256`更新

## Evidence
- 実行Command:
- PASS／FAIL／SKIPPED:
- Artifact path:
- 未実行項目と理由:
```

## Agent Response Requirement

完了報告には最低限次を含めます。

- 変更File
- 設計判断
- 実行したValidation
- 実行できなかったValidation
- 既知Risk／Compatibility impact
- 生成Artifactの場所
