# 02. Architecture and Data Flow

## 1. Logical Architecture

```text
Windows 11
└─ WSL2 Ubuntu / Linux filesystem
   └─ yocto-docker-env/
      ├─ setup.sh / Makefile                 Host orchestration
      ├─ scripts/                            Host entrypoints
      ├─ docker/                             Image and Compose definitions
      ├─ config/                             Canonical locks and managed config
      ├─ workspace/                          Source and build state
      ├─ cache/                              Downloads and SSTATE
      ├─ artifacts/                          Normal logs and evidence
      ├─ walkthrough/runs/<run-id>/           Isolated walkthrough state
      ├─ docs/                               Human operation documents
      └─ copilot-knowledge/                  Development handoff knowledge
```

## 2. Service Boundary

### `yocto-build`

用途:

- qemux86-64／Raspberry Pi 4 Build
- QEMU起動
- Build Operator Agent互換検証・Full E2E
- Repository／Layer／Artifact調査

重要特性:

- fixed user `yocto`
- Host UID／GIDでBuild
- sudo利用可
- `workspace/`全体を書込み可能でmount
- 通常Evidenceは`/work/evidence`

### `yocto-walkthrough-operator`

用途:

- Independent Human Walkthrough

重要特性:

- `ENABLE_SUDO=0`
- read-only root filesystem
- `cap_drop: ALL`
- `no-new-privileges:true`
- Source repositoriesは個別read-only mount
- Agent、Verification、通常Artifactsを非mount
- Run固有Workspace、Evidenceのみwrite

## 3. Mount and Persistence Map

| Host | Container | Access | Meaning |
|---|---|---|---|
| `workspace/` | `/work` | RW in normal service | Source、Build、Agent |
| `cache/downloads/` | `/cache/downloads` | RW | Yocto DL_DIR |
| `cache/sstate-cache/` | `/cache/sstate-cache` | RW | Yocto SSTATE_DIR |
| `artifacts/` | `/artifacts` | RW in normal service | Log、Image、Evidence |
| `artifacts/evidence/` | `/work/evidence` | RW in normal service | Agent／Live Evidence |
| `walkthrough/runs/<id>/workspace` | `/work` | RW in operator | Run固有Build space |
| `workspace/poky`等 | `/work/poky`等 | RO in operator | Locked source |
| `walkthrough/runs/<id>/operator_materials` | `/operator/materials` | RO | Operator教材 |
| `walkthrough/runs/<id>/evidence` | `/evidence` | RW | Run固有Evidence |

## 4. Configuration Flow

```text
VERSION
  └─ scripts/init-directories.sh
       └─ docker/.env image tags

config/repositories.lock.env
  ├─ clone-*.sh
  └─ verify-repositories.sh

config/local.conf.managed
  └─ init-build-qemu.sh
       └─ workspace/build-qemu/conf/local.conf managed block

config/local.conf.rpi4.managed
  └─ init-build-rpi4.sh
       └─ workspace/build-rpi4/conf/local.conf managed block
```

`docker/.env`にはComposeが実際に参照する値だけを置きます。Repository branch／revisionは`.env`へ重複させません。

## 5. Build Data Flow

```text
Host command
→ docker compose exec
→ set +u
→ source poky/oe-init-build-env <build-dir>
→ BitBake
→ tmp/deploy/images/<machine>
→ Host workspace persistence
→ console log / evidence persistence
```

## 6. Trust Boundary

通常Build環境は開発者向けであり、Source変更とsudoを許容します。Walkthrough Operatorは評価の独立性を優先し、見せるSource・教材・Evidenceを制限します。この2つのServiceを統合しないでください。

物理媒体書込みはさらに別のAuthority boundaryです。通常Composeへ権限を追加して近道を作らないでください。
