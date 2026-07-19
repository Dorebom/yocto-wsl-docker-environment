# 01. Scope and Requirements

## 1. Product Goal

Windows 11のWSL2上にあるLinux filesystemからDockerを利用し、Yocto Project ScarthgapのBuild／Test環境を再現可能かつ安全に構築することが目的です。

対象Workflowは次です。

- qemux86-64向けImageのBuild
- QEMUによる`core-image-minimal`等の起動
- Raspberry Pi 4 64-bit向けImageのBuild
- Build Operator Agent成果物のread-only互換確認
- Independent Human Walkthrough用の隔離Operator環境
- Download／SSTATE Cache、Artifact、EvidenceのHost永続化

## 2. Functional Requirements

### FR-01 Host Setup

- WSL2 Ubuntu上で動作すること
- RepositoryをWSL Linux filesystem上へ配置すること
- Host UID／GIDを非root container userへ対応付けること
- `setup.sh`から安全な順序で初期構築できること

### FR-02 Repository Lock

- Poky、meta-openembedded、meta-raspberrypiをexact 40-character commit SHAへ固定すること
- Working Treeがdirty、またはlocked revision不一致なら検証を失敗させること
- Branch名は互換系列の説明、commit SHAは再現性の正本として扱うこと

### FR-03 qemux86-64 Build and Boot

- `/work/build-qemu`を既定Build Directoryとすること
- `config/local.conf.managed`をqemu managed configurationの正本とすること
- `DL_DIR=/cache/downloads`、`SSTATE_DIR=/cache/sstate-cache`を利用すること
- `runqemu ... nographic slirp`でHost network device追加なしに起動できる構成を維持すること

### FR-04 Raspberry Pi 4 Build

- `raspberrypi4-64`を対象Machineとすること
- qemuとは別の`/work/build-rpi4`を使用すること
- `meta-raspberrypi`および必要なmeta-openembedded layerを使用すること
- `wic.bz2`生成をmanaged configurationに含めること

### FR-05 Agent Compatibility

- Agent成果物を`workspace/yocto_level1_canonical_dual_use/`へ配置できること
- read-only互換検証でAgent sourceを変更しないこと
- Trial互換aliasからsource patchやcopyを行わないこと

### FR-06 Independent Walkthrough

- 通常Build containerと別Service／Profileを使用すること
- OperatorからAgent、Verification、過去Evidenceを参照できないこと
- Source Repositoryはread-onlyでmountすること
- Run固有WorkspaceとEvidenceのみ書込み可能とすること
- Run IDを再利用しないこと
- Operator教材Manifestは教材Directory基準の相対Pathで生成すること
- 空教材Directoryでは空Manifestを生成し、標準入力hashを記録しないこと

### FR-07 Persistence

- Source／Build状態は`workspace/`へ保存すること
- Downloadは`cache/downloads/`へ保存すること
- SSTATEは`cache/sstate-cache/`へ保存すること
- 通常Evidenceは`artifacts/evidence/`へ保存すること
- Walkthrough Evidenceは`walkthrough/runs/<run-id>/evidence/`へ分離すること

## 3. Quality Requirements

- Shell scriptはLF、実行権限あり、`bash -n`を通過すること
- Shell scriptは原則`set -euo pipefail`を使用すること
- `oe-init-build-env`をsourceする箇所ではnounsetを一時解除すること
- Compose YAMLがPyYAMLと`docker compose config`で解釈可能なこと
- Secret、private key、tokenをRepositoryへ含めないこと
- 現行Versionは`VERSION`を単一のmachine-readable sourceとすること
- Package変更時に`MANIFEST.sha256`を再生成すること

## 4. Out of Scope

- 通常ComposeからのmicroSD／block device直接書込み
- `privileged: true`やHost全`/dev` mountによるDeployment
- Hardware固有Boot成功の保証
- Docker base imageおよびUbuntu apt packageのbit-for-bit固定
- Agent sourceの自動修正


## Host Python requirement

Host-side validation uses a deterministic interpreter policy: default `/usr/bin/python3`, explicit override only via `YOCTO_HOST_PYTHON`. PATH/pyenv shims must not silently change the interpreter used for PyYAML-dependent validation.
