#!/usr/bin/env python3
from __future__ import annotations

import os
import re
import subprocess
import tempfile
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]

required = [
    "VERSION",
    "setup.sh",
    "config/repositories.lock.env",
    "config/local.conf.managed",
    "config/local.conf.rpi4.managed",
    "docker/Dockerfile.yocto-build",
    "docker/compose.yaml",
    "docker/.env.example",
    "scripts/init-directories.sh",
    "scripts/verify-host.sh",
    "scripts/verify-container.sh",
    "scripts/clone-poky.sh",
    "scripts/clone-meta-openembedded.sh",
    "scripts/clone-meta-raspberrypi.sh",
    "scripts/verify-repositories.sh",
    "scripts/init-build-qemu.sh",
    "scripts/init-build-rpi4.sh",
    "scripts/build-qemu.sh",
    "scripts/build-rpi4.sh",
    "scripts/verify-agent-readonly.sh",
    "scripts/prepare-walkthrough-run.sh",
    "scripts/build-walkthrough-container.sh",
    "scripts/start-walkthrough-operator.sh",
    "scripts/verify-walkthrough-operator.sh",
    "scripts/enter-walkthrough-operator.sh",
    "scripts/stop-walkthrough-operator.sh",
    "docs/08_WALKTHROUGH_OPERATOR.md",
    "docs/00_MOC.md",
    "docs/01_QUICKSTART.md",
    "docs/02_WORKFLOWS.md",
    "docs/03_OPERATIONS_AND_DATA.md",
    "docs/06_SCRIPTS_REFERENCE.md",
    "scripts/README.md",
    "README.md",
    "LICENSE",
    "THIRD_PARTY_NOTICES.md",
    ".gitattributes",
    "AGENTS.md",
    ".github/copilot-instructions.md",
    ".github/instructions/shell.instructions.md",
    ".github/instructions/docker-config.instructions.md",
    ".github/instructions/documentation.instructions.md",
    ".github/instructions/tests.instructions.md",
    "copilot-knowledge/README.md",
    "copilot-knowledge/00_MOC.md",
    "copilot-knowledge/01_SCOPE_AND_REQUIREMENTS.md",
    "copilot-knowledge/02_ARCHITECTURE_AND_DATAFLOW.md",
    "copilot-knowledge/03_DESIGN_DECISIONS.md",
    "copilot-knowledge/04_BUILD_TEST_AND_OPERATIONS.md",
    "copilot-knowledge/05_VALIDATED_BASELINE.md",
    "copilot-knowledge/06_CHANGE_RULES_AND_ACCEPTANCE.md",
    "copilot-knowledge/07_KNOWN_LIMITATIONS_AND_OPEN_ITEMS.md",
    "copilot-knowledge/08_TASK_HANDOFF_TEMPLATE.md",
    "copilot-knowledge/knowledge-index.yaml",
]

for rel in required:
    assert (ROOT / rel).exists(), f"missing: {rel}"

package_version = (ROOT / "VERSION").read_text(encoding="utf-8").strip()
assert re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", package_version), "VERSION must be semantic x.y.z"
assert not (ROOT / "extras/build_operator_agent_trial").exists()

# Current package version has a single machine-readable source. User-facing
# entry documents must agree with it, while Compose fallbacks remain version-neutral.
env_example = (ROOT / "docker/.env.example").read_text(encoding="utf-8")
for ineffective in ["USERNAME=", "POKY_BRANCH="]:
    assert ineffective not in env_example, f"ineffective .env key remains: {ineffective}"
assert f"v{package_version}" not in env_example
for rel, token in [
    ("README.md", f"Version {package_version}"),
    ("docs/00_MOC.md", f"**{package_version}**"),
    ("docs/01_QUICKSTART.md", f"v{package_version}"),
    ("VALIDATION_REPORT.md", f"v{package_version}"),
    ("copilot-knowledge/00_MOC.md", f"**{package_version}**"),
    ("copilot-knowledge/05_VALIDATED_BASELINE.md", f"`{package_version}`"),
]:
    assert token in (ROOT / rel).read_text(encoding="utf-8"), f"version mismatch: {rel}"

knowledge_index = yaml.safe_load(
    (ROOT / "copilot-knowledge/knowledge-index.yaml").read_text(encoding="utf-8")
)
assert str(knowledge_index["package_version"]) == package_version
assert knowledge_index["entrypoints"]["validation"] == "make validate"
assert "walkthrough_operator_isolation" in knowledge_index["critical_invariants"]

init_dirs = (ROOT / "scripts/init-directories.sh").read_text(encoding="utf-8")
assert 'PACKAGE_VERSION="$(<"${PROJECT_ROOT}/VERSION")"' in init_dirs
for ineffective in ["USERNAME=yocto", "POKY_BRANCH=scarthgap"]:
    assert ineffective not in init_dirs, f"ineffective generated .env key remains: {ineffective}"

qemu_init = (ROOT / "scripts/init-build-qemu.sh").read_text(encoding="utf-8")
assert "/opt/yocto-env/config/local.conf.managed" in qemu_init
assert "template_path.read_text" in qemu_init

validate_package = (ROOT / "scripts/validate-package.sh").read_text(encoding="utf-8")
assert "import yaml" in validate_package
assert "sudo apt install python3-yaml" in validate_package

prepare = (ROOT / "scripts/prepare-walkthrough-run.sh").read_text(encoding="utf-8")
assert "xargs -0 -r sha256sum" in prepare
assert 'cd "${RUN_ROOT}/operator_materials"' in prepare


copilot_instruction = (ROOT / ".github/copilot-instructions.md").read_text(encoding="utf-8")
for token in [
    "copilot-knowledge/00_MOC.md",
    "make validate",
    "set +u",
    "privileged: true",
    "MANIFEST.sha256",
]:
    assert token in copilot_instruction, f"Copilot instruction token missing: {token}"

agents_instruction = (ROOT / "AGENTS.md").read_text(encoding="utf-8")
for token in ["Required reading", "Design Decision", "make validate", "Do not claim PASS"]:
    assert token in agents_instruction, f"AGENTS.md token missing: {token}"

instruction_files = sorted((ROOT / ".github/instructions").glob("*.instructions.md"))
assert len(instruction_files) >= 4
for instruction_path in instruction_files:
    instruction_text = instruction_path.read_text(encoding="utf-8")
    frontmatter = re.match(r"^---\napplyTo: \"[^\"]+\"\n---\n", instruction_text)
    assert frontmatter, f"invalid instruction frontmatter: {instruction_path.relative_to(ROOT)}"

knowledge_moc = (ROOT / "copilot-knowledge/00_MOC.md").read_text(encoding="utf-8")
for token in [
    "01_SCOPE_AND_REQUIREMENTS.md",
    "03_DESIGN_DECISIONS.md",
    "05_VALIDATED_BASELINE.md",
    "07_KNOWN_LIMITATIONS_AND_OPEN_ITEMS.md",
    "knowledge-index.yaml",
]:
    assert token in knowledge_moc, f"Copilot knowledge MOC missing: {token}"

compose = yaml.safe_load((ROOT / "docker/compose.yaml").read_text(encoding="utf-8"))
services = compose["services"]
normal = services["yocto-build"]
operator = services["yocto-walkthrough-operator"]

assert normal["container_name"] == "yocto-build"
normal_volumes = set(normal["volumes"])
for expected in {
    "../workspace:/work",
    "../cache/downloads:/cache/downloads",
    "../cache/sstate-cache:/cache/sstate-cache",
    "../artifacts:/artifacts",
    "../artifacts/evidence:/work/evidence",
}:
    assert expected in normal_volumes, f"missing normal volume: {expected}"

assert operator["profiles"] == ["walkthrough"]
assert operator["container_name"] == "yocto-walkthrough-operator"
assert operator["read_only"] is True
assert operator["cap_drop"] == ["ALL"]
assert "no-new-privileges:true" in operator["security_opt"]
assert "privileged" not in operator
assert "devices" not in operator
operator_volumes = set(operator["volumes"])
for expected in {
    "../workspace/poky:/work/poky:ro",
    "../workspace/meta-openembedded:/work/meta-openembedded:ro",
    "../workspace/meta-raspberrypi:/work/meta-raspberrypi:ro",
    "../walkthrough/runs/${WALKTHROUGH_RUN_ID:-not-prepared}/operator_materials:/operator/materials:ro",
    "../walkthrough/runs/${WALKTHROUGH_RUN_ID:-not-prepared}/evidence:/evidence",
}:
    assert expected in operator_volumes, f"missing operator volume: {expected}"
for forbidden in ["../workspace:/work", "../artifacts:/artifacts", "/dev:/dev"]:
    assert forbidden not in operator_volumes, f"forbidden operator volume: {forbidden}"
operator_blob = "\n".join(operator_volumes)
for forbidden in ["/agent", "/verification", "/artifacts"]:
    assert forbidden not in operator_blob

dockerfile = (ROOT / "docker/Dockerfile.yocto-build").read_text(encoding="utf-8")
for token in [
    "FROM ubuntu:24.04",
    "ARG ENABLE_SUDO=1",
    'test "${USERNAME}" = "yocto"',
    "iproute2",
    "bzip2",
    "util-linux",
    "USER ${USERNAME}",
    'if [[ "${ENABLE_SUDO}" == "1" ]]',
]:
    assert token in dockerfile, f"Dockerfile token missing: {token}"

lock_text = (ROOT / "config/repositories.lock.env").read_text(encoding="utf-8")
for key in ["POKY_REVISION", "META_OPENEMBEDDED_REVISION", "META_RASPBERRYPI_REVISION"]:
    match = re.search(rf"^{key}=([0-9a-f]{{40}})$", lock_text, re.MULTILINE)
    assert match, f"invalid or missing lock: {key}"

for path in ROOT.rglob("*.sh"):
    assert os.access(path, os.X_OK), f"not executable: {path.relative_to(ROOT)}"
    assert b"\r\n" not in path.read_bytes(), f"CRLF detected: {path.relative_to(ROOT)}"
    subprocess.run(["bash", "-n", str(path)], check=True)

# A host-side single-quoted `bash -lc` payload cannot contain another single
# quote: shell parsing would silently remove it before the container sees the
# Python or shell source.
for path in ROOT.rglob("*.sh"):
    script_text = path.read_text(encoding="utf-8")
    if "bash -lc '" in script_text:
        payload = script_text.split("bash -lc '", 1)[1].rsplit("\n'", 1)[0]
        assert "'" not in payload, f"single quote inside bash -lc payload: {path.relative_to(ROOT)}"

# oe-init-build-env must be sourced with nounset disabled.
env_scripts = [
    "scripts/init-build-qemu.sh",
    "scripts/add-meta-openembedded-layers.sh",
    "scripts/build-qemu.sh",
    "scripts/run-qemu.sh",
    "scripts/init-build-rpi4.sh",
    "scripts/build-rpi4.sh",
]
for rel in env_scripts:
    script_text = (ROOT / rel).read_text(encoding="utf-8")
    assert "set +u" in script_text, f"nounset guard missing: {rel}"
    assert "oe-init-build-env" in script_text

with tempfile.TemporaryDirectory() as tmpdir:
    fake_env = Path(tmpdir) / "fake-oe-init-build-env"
    fake_env.write_text(
        '#!/usr/bin/env bash\n'
        'if [ -n "$BBSERVER" ]; then :; fi\n'
        'export BB_ENV_EXTRAWHITE="${BB_ENV_EXTRAWHITE:-}"\n',
        encoding="utf-8",
    )
    subprocess.run(
        ["bash", "-lc", f'set -eo pipefail; set +u; source "{fake_env}"; true'],
        check=True,
    )

run_qemu = (ROOT / "scripts/run-qemu.sh").read_text(encoding="utf-8")
assert 'exec runqemu "$MACHINE" "$IMAGE" nographic slirp' in run_qemu

rpi_init = (ROOT / "scripts/init-build-rpi4.sh").read_text(encoding="utf-8")
for token in ["raspberrypi4-64", "/work/meta-raspberrypi", "local.conf.rpi4.managed"]:
    assert token in rpi_init

agent_verify = (ROOT / "scripts/verify-agent-readonly.sh").read_text(encoding="utf-8")
for token in ["sha256sum", "cmp -s", "PYTHONDONTWRITEBYTECODE=1", "test_yocto_shell.py", "test_layer_inspector.py"]:
    assert token in agent_verify
installer = (ROOT / "scripts/install-agent-trial-kit.sh").read_text(encoding="utf-8")
assert "deprecated" in installer
assert "verify-agent-readonly.sh" in installer
assert "cp " not in installer
assert "apply_agent_runtime_compat_fixes.py" not in installer

host_verify = (ROOT / "scripts/verify-host.sh").read_text(encoding="utf-8")
for token in ["disk_required=150", "memory_required=16", "lsblk", "ip getent"]:
    assert token in host_verify

walkthrough_verify = (ROOT / "scripts/verify-walkthrough-operator.sh").read_text(encoding="utf-8")
for token in [
    "sudo -n true",
    "NoNewPrivs",
    "test ! -e /work/agent",
    "test ! -e /work/verification",
    "test ! -w /work/poky",
]:
    assert token in walkthrough_verify

prepare = (ROOT / "scripts/prepare-walkthrough-run.sh").read_text(encoding="utf-8")
for token in ["Run ID already exists", "operator_materials_manifest.sha256", "CACHE_POLICY=WARM_DECLARED"]:
    assert token in prepare

setup = (ROOT / "setup.sh").read_text(encoding="utf-8")
for token in ["--with-rpi4", "--all-layers", "clone-meta-raspberrypi.sh", "init-build-rpi4.sh"]:
    assert token in setup



# Every Markdown note under docs/ must have a numeric filename prefix and the
# same number at the start of its H1 title.
doc_markdown = sorted((ROOT / "docs").glob("*.md"))
assert doc_markdown, "docs Markdown files are missing"
seen_doc_numbers: set[str] = set()
for doc_path in doc_markdown:
    match = re.match(r"^(\d{2})_.+\.md$", doc_path.name)
    assert match, f"docs filename is not numbered: {doc_path.name}"
    number = match.group(1)
    assert number not in seen_doc_numbers, f"duplicate docs number: {number}"
    seen_doc_numbers.add(number)
    first_line = doc_path.read_text(encoding="utf-8").splitlines()[0]
    assert first_line.startswith(f"# {number}. "), (
        f"docs H1 number mismatch: {doc_path.name}: {first_line}"
    )
print("documentation numbering validation: PASS")

# Documentation navigation and script coverage.
moc = (ROOT / "docs/00_MOC.md").read_text(encoding="utf-8")
script_reference = (ROOT / "docs/06_SCRIPTS_REFERENCE.md").read_text(encoding="utf-8")
for token in ["01_QUICKSTART.md", "02_WORKFLOWS.md", "06_SCRIPTS_REFERENCE.md", "04_ARCHITECTURE.md", "09_TROUBLESHOOTING.md", "../copilot-knowledge/00_MOC.md"]:
    assert token in moc, f"MOC navigation missing: {token}"
for script_path in sorted((ROOT / "scripts").glob("*.sh")):
    if script_path.name == "lib.sh":
        assert script_path.name in script_reference
    else:
        assert script_path.name in script_reference, f"script documentation missing: {script_path.name}"
print("documentation MOC validation: PASS")
print("script reference coverage validation: PASS")

# Resolve local Markdown links. Ignore URL links and pure anchors.
markdown_link = re.compile(r"\[[^\]]+\]\(([^)]+)\)")
for markdown_path in [
    ROOT / "README.md",
    ROOT / "AGENTS.md",
    ROOT / ".github/copilot-instructions.md",
    *sorted((ROOT / ".github/instructions").glob("*.md")),
    *sorted((ROOT / "docs").glob("*.md")),
    ROOT / "scripts/README.md",
    *sorted((ROOT / "copilot-knowledge").glob("*.md")),
]:
    text = markdown_path.read_text(encoding="utf-8")
    for target in markdown_link.findall(text):
        target = target.strip().split("#", 1)[0]
        if not target or "://" in target or target.startswith("mailto:"):
            continue
        resolved = (markdown_path.parent / target).resolve()
        assert resolved.exists(), f"broken Markdown link: {markdown_path.relative_to(ROOT)} -> {target}"
print("documentation local-link validation: PASS")
print("Copilot handoff knowledge validation: PASS")
print("Copilot instruction validation: PASS")

print("package layout validation: PASS")
print("repository lock validation: PASS")
print("oe-init nounset regression validation: PASS")
print("runqemu slirp regression validation: PASS")
print("Raspberry Pi 4 workflow validation: PASS")
print("Agent read-only integration validation: PASS")
print("walkthrough operator isolation validation: PASS")
