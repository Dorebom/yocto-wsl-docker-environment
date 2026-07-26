# 10. Project Status

> Package Version: **1.1.8**  
> Yocto series: Scarthgap  
> Publication status: **GitHub source publication ready**

## Current baseline

- Ubuntu 24.04 based non-root `yocto` build container
- exact commit locks for Poky, meta-openembedded and meta-raspberrypi
- separated `qemu-default`, `l2a-systemd` and Raspberry Pi 4 build paths
- persistent downloads, sstate and Evidence directories
- isolated Independent Human Walkthrough service
- deterministic Host Python selection and environment fingerprint
- package validation through `make validate`

## Publication boundary

This Repository publishes source, configuration, scripts and documentation. It does not include:

- Yocto source checkouts under `workspace/`
- downloads or sstate cache
- generated images, logs or Evidence
- `docker/.env`
- credentials, private keys or user-specific absolute paths

## Validation boundary

The v1.1.8 package was statically validated in the package-generation environment. Docker daemon, BitBake, QEMU and Raspberry Pi hardware results are not newly claimed unless explicitly listed in [12_VALIDATION_REPORT.md](12_VALIDATION_REPORT.md).
