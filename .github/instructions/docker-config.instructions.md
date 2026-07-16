---
applyTo: "docker/**,config/**"
---

Keep the normal service and independent Walkthrough Operator as separate trust boundaries. Do not add `privileged: true`, broad `/dev` mounts, Docker socket mounts, or physical-media writes to normal Compose.

Keep user name `yocto`, reject UID 0, and preserve Host UID/GID mapping. Keep Operator sudo disabled, root filesystem read-only, all capabilities dropped, and `no-new-privileges` enabled.

Treat `VERSION`, `config/repositories.lock.env`, and `config/local.conf*.managed` as canonical sources. Do not duplicate ineffective values in `.env`.
