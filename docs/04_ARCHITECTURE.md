# 04. アーキテクチャと永続化境界

> ナビゲーション: [MOC](00_MOC.md) / [Quick Start](01_QUICKSTART.md) / [Workflows](02_WORKFLOWS.md) / [Scripts](06_SCRIPTS_REFERENCE.md) / [Troubleshooting](09_TROUBLESHOOTING.md)


```text
Windows 11
└─ WSL2 Ubuntu (Linux filesystem)
   └─ ~/yocto-docker-env/
      ├─ docker/
      ├─ workspace/
      │  ├─ poky/                 pinned, shared source
      │  ├─ meta-openembedded/    pinned, shared source
      │  ├─ meta-raspberrypi/     pinned, shared source
      │  ├─ build-qemu/
      │  └─ build-rpi4/
      ├─ cache/
      │  ├─ downloads/
      │  └─ sstate-cache/
      ├─ artifacts/
      │  ├─ logs/
      │  ├─ images/
      │  └─ evidence/             mounted at /work/evidence
      └─ walkthrough/runs/<run-id>/
         ├─ workspace/            run-specific writable build space
         ├─ operator_materials/   read-only in operator container
         └─ evidence/             run-specific writable evidence
```

## 通常ビルドサービス

`yocto-build`は開発Workspace全体をmountします。Build Engineering、Agent Full E2E、Failure／Recovery Live試験で使用します。既存の開発互換性を維持するため、sudoは利用可能です。

## Independent Operator専用サービス

`yocto-walkthrough-operator`は、通常開発環境とは分離したCompose Profileと専用Image設定を使用します。

主な制約:

- fixed user `yocto`
- `ENABLE_SUDO=0`
- read-only container root
- `cap_drop: ALL`
- `no-new-privileges`
- Agent and Verification are not mounted
- past Evidence and `/artifacts` are not mounted
- source repositories are individually mounted read-only
- only run-specific workspace and Evidence are writable
- each Run ID is immutable and non-reusable

## Evidenceの保存境界

通常ビルドサービスでは、次の対応関係でEvidenceを保存します。

```text
host artifacts/evidence <-> container /work/evidence
```

Operatorサービスでは、次の対応関係でEvidenceを保存します。

```text
host walkthrough/runs/<run-id>/evidence <-> container /evidence
```

Independent Operatorが過去のAgent Evidenceや検証結果を閲覧できないよう、両者は意図的に分離しています。

## RepositoryのRevision固定

`config/repositories.lock.env`をRevision正本として使用します。Branch名は互換性の文脈を示し、完全なcommit SHAは再現性を保証します。Working Treeがdirty、またはSHAが不一致の場合は処理を停止します。

## 物理媒体の安全境界

どのサービスにもprivileged権限を与えず、Hostの全deviceもmountしません。イメージ書き込みは通常ビルドProfileの外で実施し、別途Authority判断を必要とします。
