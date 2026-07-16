# 07. Build Operator Agentとの連携

> ナビゲーション: [MOC](00_MOC.md) / [Quick Start](01_QUICKSTART.md) / [Workflows](02_WORKFLOWS.md) / [Scripts](06_SCRIPTS_REFERENCE.md) / [Troubleshooting](09_TROUBLESHOOTING.md)


## InstallやPatch適用を行わない方針

v1.1.0以降では、Trial用スクリプトをAgentへコピーせず、Agent SourceにもPatchを適用しません。検証済みAgentパッケージには、必要な機能がすでに含まれています。

- `oe-init-build-env` nounset compatibility
- Scarthgap `show-machines` fallback
- Full E2E scripts
- Failure/Recovery live harnesses

旧Installerコマンドは、非推奨の互換Aliasとしてのみ残しています。

## Read-only互換検証

```bash
./scripts/verify-agent-readonly.sh
```

この検証では、次を実施します。

1. 実行前にAgent Source／TestのSHA-256一覧を取得
2. Python構文を確認
3. Runtime互換条件を確認
4. `test_yocto_shell.py`を実行
5. `test_layer_inspector.py`を実行
6. 実行後にSHA-256を再比較

Sourceに変更が発生した場合、検証は失敗します。

## Full E2Eの実行

通常ビルドContainerへ入ります。

```bash
./scripts/enter-container.sh
cd /work/yocto_level1_canonical_dual_use
./create_qemu_full_e2e_request.sh
```

最新のRequestを次のコマンドで実行します。

```bash
REQUEST_FILE="$(ls -1t requests/agent-full-e2e-*.yaml | head -1)"
AGENT_E2E_EXECUTION_KIND=LIVE_WSL2_POKY \
python3 run_build_operator_full_e2e.py "${REQUEST_FILE}"
```

Evidenceは`/work/evidence`へ保存され、Host側の`artifacts/evidence`へ永続化されます。

## Independent Walkthrough時の制約

`yocto-walkthrough-operator`へAgent Projectをmountしてはいけません。Operator Profileは、Human教材だけで作業を完遂できるかを確認するための環境です。
