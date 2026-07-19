#!/usr/bin/env python3
from __future__ import annotations

import argparse
import re
import subprocess
from pathlib import Path

SUPPORTED = {"qemu-default", "l2a-systemd"}
PROFILE_MARKER_RE = re.compile(r'^# BUILD_PROFILE = "([A-Za-z0-9_.-]+)"$', re.MULTILINE)


def bitbake_value(text: str, name: str) -> str:
    pattern = re.compile(rf'^{re.escape(name)}="(.*)"$', re.MULTILINE)
    matches = pattern.findall(text)
    if not matches:
        raise SystemExit(f"Unable to resolve {name} from bitbake -e")
    return matches[-1]


def main() -> int:
    parser = argparse.ArgumentParser(description="Verify the effective Yocto build profile")
    parser.add_argument("--profile", required=True, choices=["auto", *sorted(SUPPORTED)])
    parser.add_argument("--local-conf", required=True, type=Path)
    parser.add_argument("--machine", required=True)
    args = parser.parse_args()

    local_text = args.local_conf.read_text(encoding="utf-8")
    marker_matches = PROFILE_MARKER_RE.findall(local_text)
    if len(marker_matches) != 1:
        raise SystemExit(
            f"Expected exactly one BUILD_PROFILE marker in {args.local_conf}, found={marker_matches}"
        )
    profile = marker_matches[0]
    if profile not in SUPPORTED:
        raise SystemExit(f"Unsupported BUILD_PROFILE marker in {args.local_conf}: {profile}")
    if args.profile != "auto" and args.profile != profile:
        raise SystemExit(
            f"Build profile marker mismatch: expected={args.profile}, actual={profile}"
        )

    proc = subprocess.run(["bitbake", "-e"], text=True, capture_output=True, check=False)
    if proc.returncode != 0:
        if proc.stderr:
            print(proc.stderr, end="")
        raise SystemExit(f"bitbake -e failed with exit code {proc.returncode}")

    machine = bitbake_value(proc.stdout, "MACHINE")
    init_manager = bitbake_value(proc.stdout, "INIT_MANAGER")
    distro_features = set(bitbake_value(proc.stdout, "DISTRO_FEATURES").split())

    if machine != args.machine:
        raise SystemExit(f"MACHINE mismatch: expected={args.machine}, actual={machine}")

    if profile == "l2a-systemd":
        if init_manager != "systemd":
            raise SystemExit(f"l2a-systemd requires INIT_MANAGER=systemd, actual={init_manager}")
        missing = {"systemd", "usrmerge"} - distro_features
        if missing:
            raise SystemExit(
                "l2a-systemd missing required DISTRO_FEATURES: " + ",".join(sorted(missing))
            )

    print(f"BUILD_PROFILE={profile}")
    print(f"MACHINE={machine}")
    print(f"INIT_MANAGER={init_manager}")
    print(f"DISTRO_FEATURES_SYSTEMD={'true' if 'systemd' in distro_features else 'false'}")
    print(f"DISTRO_FEATURES_USRMERGE={'true' if 'usrmerge' in distro_features else 'false'}")
    print("Build profile verification: PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
