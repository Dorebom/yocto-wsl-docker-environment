# 11. GitHub Publication Guide

## Recommended Repository name

```text
yocto-wsl-docker-environment
```

## Repository description

```text
Reproducible Yocto Project Scarthgap build and validation environment for Windows 11 WSL2 and Docker, including QEMU, Raspberry Pi 4, persistent caches, Evidence workflows and isolated operator walkthroughs.
```

## Before the first push

```bash
make validate
git status --short
git ls-files | grep -E '(^|/)(workspace|cache|artifacts|walkthrough/runs)/' || true
```

Only `.gitkeep` files should be tracked in generated-data directories. Confirm that `docker/.env`, keys, tokens, host-specific paths and build outputs are absent.

## Suggested GitHub settings

- default branch: `main`
- enable branch protection after the initial import
- require the `Static validation` workflow before merge
- disable force-push on `main`
- use GitHub Releases for versioned ZIPs and release notes
- do not publish cache, Evidence or Yocto-generated images as source-tree files

## Support and security

- contribution rules: [../../CONTRIBUTING.md](../../CONTRIBUTING.md)
- security reports: [../../SECURITY.md](../../SECURITY.md)
- third-party information: [../../THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md)
