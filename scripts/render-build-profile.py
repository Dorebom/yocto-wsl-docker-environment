#!/usr/bin/env python3
from __future__ import annotations

import argparse
import re
from pathlib import Path


def is_managed_begin(line: str) -> bool:
    if line == "# BEGIN yocto-docker-env managed block":
        return True
    if line.startswith("# BEGIN yocto-docker-env ") and "qemux86-64 managed block" in line:
        return True
    return bool(re.fullmatch(r"# BEGIN yocto-docker-env build-profile [A-Za-z0-9_.-]+ managed block", line))


def is_managed_end(line: str) -> bool:
    if line == "# END yocto-docker-env managed block":
        return True
    if line.startswith("# END yocto-docker-env ") and "qemux86-64 managed block" in line:
        return True
    return bool(re.fullmatch(r"# END yocto-docker-env build-profile [A-Za-z0-9_.-]+ managed block", line))


def render(local_conf: Path, template_path: Path, machine: str, profile: str) -> None:
    text = local_conf.read_text(encoding="utf-8")
    template = template_path.read_text(encoding="utf-8").strip()

    profile_marker = f'# BUILD_PROFILE = "{profile}"'
    if profile_marker not in template:
        raise SystemExit(f"Build profile marker mismatch in {template_path}: expected {profile_marker}")

    template, count = re.subn(
        r'^MACHINE\s+\?\?=.*$',
        f'MACHINE ??= "{machine}"',
        template,
        count=1,
        flags=re.MULTILINE,
    )
    if count != 1:
        raise SystemExit(f"MACHINE setting not found in {template_path}")

    out: list[str] = []
    skipping = False
    for line in text.splitlines():
        if not skipping and is_managed_begin(line):
            skipping = True
            continue
        if skipping and is_managed_end(line):
            skipping = False
            continue
        if not skipping:
            out.append(line)
    if skipping:
        raise SystemExit("Unclosed yocto-docker-env managed block in local.conf")

    base = "\n".join(out).rstrip()
    rendered = (base + "\n\n" if base else "") + template + "\n"
    local_conf.write_text(rendered, encoding="utf-8")

    final = local_conf.read_text(encoding="utf-8")
    if profile_marker not in final:
        raise SystemExit("Rendered local.conf does not contain the selected build profile marker")
    if f'MACHINE ??= "{machine}"' not in final:
        raise SystemExit("Rendered local.conf does not contain the requested MACHINE")
    if 'DL_DIR ?= "/cache/downloads"' not in final:
        raise SystemExit("Rendered local.conf lost managed DL_DIR")
    if 'SSTATE_DIR ?= "/cache/sstate-cache"' not in final:
        raise SystemExit("Rendered local.conf lost managed SSTATE_DIR")


def main() -> int:
    parser = argparse.ArgumentParser(description="Render a canonical Yocto build profile into local.conf")
    parser.add_argument("--local-conf", required=True, type=Path)
    parser.add_argument("--template", required=True, type=Path)
    parser.add_argument("--machine", required=True)
    parser.add_argument("--profile", required=True)
    args = parser.parse_args()
    render(args.local_conf, args.template, args.machine, args.profile)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
