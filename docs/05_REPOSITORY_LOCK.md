# 05. Repository Revision固定ポリシー

> ナビゲーション: [MOC](00_MOC.md) / [Quick Start](01_QUICKSTART.md) / [Workflows](02_WORKFLOWS.md) / [Scripts](06_SCRIPTS_REFERENCE.md) / [Troubleshooting](09_TROUBLESHOOTING.md)


本パッケージでは、`config/repositories.lock.env`をSource Revisionの正本として使用します。

## 固定対象のRepository

- Poky, branch `scarthgap`
- meta-openembedded, branch `scarthgap`
- meta-raspberrypi, branch `scarthgap`

各cloneスクリプトは、40文字の完全なcommit SHAをdetached HEADでcheckoutします。`verify-repositories.sh`は、Revision不一致とdirtyなWorking Treeの両方を拒否します。

## 固定Revisionを更新する手順

1. Upstreamの変更内容を確認する。
2. `repositories.lock.env`の完全SHAを更新する。
3. Cleanな検証用Workspaceへcloneする。
4. qemux86-64のBuild回帰試験を実行する。
5. Raspberry Pi 4のParseおよびBuild回帰試験を実行する。
6. Agentのread-only互換試験を実行する。
7. Walkthrough Operatorの隔離検証を実行する。
8. Docker環境パッケージのVersionを更新する。
9. `MANIFEST.sha256`を再生成する。

正式なWalkthrough中に、環境変数で固定Revisionを暗黙に上書きしてはいけません。
