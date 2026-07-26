# Security Policy

## Reporting a vulnerability

Do not open a public issue containing credentials, private keys, host details or an exploitable security report. Use the Repository owner's private security-reporting channel or GitHub private vulnerability reporting when enabled.

Include the affected version, reproduction conditions, impact and any proposed mitigation.

## Supported versions

Security fixes are applied to the latest published release. Older ZIP packages are historical references and may not receive fixes.

## Security boundaries

The normal Compose service intentionally avoids broad Host device access. Physical-media writing and privileged device operations must remain separate from the ordinary build container unless a reviewed, explicit deployment workflow is used.
