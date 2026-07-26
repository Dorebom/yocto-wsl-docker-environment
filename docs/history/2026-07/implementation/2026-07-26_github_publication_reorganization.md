# GitHub Publication Reorganization — v1.1.8

## Purpose

Prepare the v1.1.7 handoff package for a clean public GitHub Repository without changing runtime behavior.

## Changes

- moved current operational documentation to `docs/canonical/`
- moved audit, implementation, historical release and validation reports to `docs/history/2026-07/`
- added GitHub publication, contribution and security guidance
- added GitHub Actions static validation
- expanded `.gitignore`
- synchronized README, Copilot knowledge, tests and manifests

## Result

Static package validation passed. Docker／BitBake／QEMU／hardware Live tests were not newly executed as part of this documentation and repository-layout change.
