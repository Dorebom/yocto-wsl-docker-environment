#!/usr/bin/env python3
from __future__ import annotations

import hashlib
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]

required = [
    "VERSION",
    "setup.sh",
    "config/repositories.lock.env",
    "config/local.conf.managed",
    "config/local.conf.l2a-systemd.managed",
    "config/local.conf.rpi4.managed",
    "docker/Dockerfile.yocto-build",
    "docker/compose.yaml",
    "docker/.env.example",
    "scripts/init-directories.sh",
    "scripts/verify-host.sh",
    "scripts/verify-host-python.sh",
    "scripts/version-fingerprint.sh",
    "scripts/init-evidence.sh",
    "scripts/verify-container.sh",
    "scripts/clone-poky.sh",
    "scripts/clone-meta-openembedded.sh",
    "scripts/clone-meta-raspberrypi.sh",
    "scripts/verify-repositories.sh",
    "scripts/init-build-qemu.sh",
    "scripts/init-build-l2a-systemd.sh",
    "scripts/verify-build-profile.sh",
    "scripts/render-build-profile.py",
    "scripts/verify-build-profile.py",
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
    "docs/canonical/08_WALKTHROUGH_OPERATOR.md",
    "docs/canonical/00_MOC.md",
    "docs/canonical/01_QUICKSTART.md",
    "docs/canonical/02_WORKFLOWS.md",
    "docs/canonical/03_OPERATIONS_AND_DATA.md",
    "docs/canonical/06_SCRIPTS_REFERENCE.md",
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
    "docs/README.md",
    "docs/canonical/README.md",
    "docs/canonical/10_PROJECT_STATUS.md",
    "docs/canonical/11_GITHUB_PUBLICATION.md",
    "docs/canonical/12_VALIDATION_REPORT.md",
    "docs/history/README.md",
    "docs/history/2026-07/README.md",
    "CONTRIBUTING.md",
    "SECURITY.md",
    ".github/workflows/static-validation.yml",
    "docker/.dockerignore",
]

for rel in required:
    assert (ROOT / rel).exists(), f"missing: {rel}"

package_version = (ROOT / "VERSION").read_text(encoding="utf-8").strip()
assert re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", package_version), "VERSION must be semantic x.y.z"
assert not (ROOT / "extras/build_operator_agent_trial").exists()
for obsolete in [
    "VALIDATION_REPORT.md",
    "DOCUMENTATION_EXPANSION_REPORT.md",
    "DOCUMENTATION_VALIDATION_REPORT.md",
    "YOCTO_DOCKER_ENVIRONMENT_V1.1.0_IMPLEMENTATION_REPORT.md",
    "RELEASE_NOTES_v1.1.7.md",
    "docs/90_V1.0.3_AUDIT.md",
]:
    assert not (ROOT / obsolete).exists(), f"historical file remains at obsolete path: {obsolete}"
assert not list(ROOT.glob("*.log")), "root log files must not be published"
assert package_version == "1.1.8", "release package must identify as v1.1.8"

# Current package version has a single machine-readable source. User-facing
# entry documents must agree with it, while Compose fallbacks remain version-neutral.
env_example = (ROOT / "docker/.env.example").read_text(encoding="utf-8")
for ineffective in ["USERNAME=", "POKY_BRANCH="]:
    assert ineffective not in env_example, f"ineffective .env key remains: {ineffective}"
assert f"v{package_version}" not in env_example
for rel, token in [
    ("README.md", f"Version {package_version}"),
    ("docs/canonical/00_MOC.md", f"**{package_version}**"),
    ("docs/canonical/01_QUICKSTART.md", f"v{package_version}"),
    ("docs/canonical/12_VALIDATION_REPORT.md", f"v{package_version}"),
    ("copilot-knowledge/00_MOC.md", f"**{package_version}**"),
    ("copilot-knowledge/05_VALIDATED_BASELINE.md", f"`{package_version}`"),
]:
    assert token in (ROOT / rel).read_text(encoding="utf-8"), f"version mismatch: {rel}"


# Version/environment fingerprint must distinguish same-version package revisions
# and expose enough identity to diagnose checkout/image/Poky/Profile drift.
fingerprint_script = ROOT / "scripts/version-fingerprint.sh"
fingerprint_run = subprocess.run(
    ["bash", str(fingerprint_script), "--machine"],
    check=True,
    capture_output=True,
    text=True,
)
fingerprint = dict(
    line.split("=", 1) for line in fingerprint_run.stdout.splitlines() if "=" in line
)
for key in [
    "PACKAGE_VERSION",
    "PACKAGE_MANIFEST_SHA256",
    "PROJECT_SOURCE_KIND",
    "PROJECT_GIT_COMMIT",
    "PROJECT_GIT_DIRTY",
    "DOCKER_IMAGE_REF",
    "DOCKER_IMAGE_ID",
    "RUNNING_CONTAINER_IMAGE_ID",
    "POKY_EXPECTED_REVISION",
    "POKY_ACTUAL_REVISION",
    "POKY_DIRTY",
    "QEMU_DEFAULT_PROFILE_MARKER",
    "QEMU_DEFAULT_MACHINE",
    "QEMU_DEFAULT_INIT_MANAGER",
    "L2A_SYSTEMD_PROFILE_MARKER",
    "L2A_SYSTEMD_MACHINE",
    "L2A_SYSTEMD_INIT_MANAGER",
    "ENVIRONMENT_FINGERPRINT_SHA256",
]:
    assert key in fingerprint, f"fingerprint key missing: {key}"
assert fingerprint["PACKAGE_VERSION"] == package_version
manifest_digest = hashlib.sha256((ROOT / "MANIFEST.sha256").read_bytes()).hexdigest()
assert fingerprint["PACKAGE_MANIFEST_SHA256"] == manifest_digest
lock_poky = re.search(r"^POKY_REVISION=([0-9a-f]{40})$", (ROOT / "config/repositories.lock.env").read_text(encoding="utf-8"), re.MULTILINE)
assert lock_poky and fingerprint["POKY_EXPECTED_REVISION"] == lock_poky.group(1)
assert re.fullmatch(r"[0-9a-f]{64}", fingerprint["ENVIRONMENT_FINGERPRINT_SHA256"])
status_text = (ROOT / "scripts/status.sh").read_text(encoding="utf-8")
assert '"${SCRIPT_DIR}/version-fingerprint.sh"' in status_text
makefile_text = (ROOT / "Makefile").read_text(encoding="utf-8")
assert "fingerprint:" in makefile_text and "./scripts/version-fingerprint.sh" in makefile_text
print("version/environment fingerprint regression validation: PASS")

# Evidence initialization is shared across manual/live verification flows. It
# must isolate attempts by RUN_ID, probe the destination before long-running
# work, avoid capturing arbitrary environment secrets, and provide stable
# Host/Container paths for the same run.
evidence_script = ROOT / "scripts/init-evidence.sh"
with tempfile.TemporaryDirectory() as tmpdir:
    env = os.environ.copy()
    env["YOCTO_EVIDENCE_ROOT"] = tmpdir
    env["EVIDENCE_SECRET_SENTINEL"] = "DO_NOT_RECORD_THIS_SECRET"
    run_id = "evidence-regression-20000101-000000"
    first = subprocess.run(
        [
            "bash",
            str(evidence_script),
            "--scope",
            "evidence-regression",
            "--run-id",
            run_id,
            "--machine",
        ],
        check=True,
        capture_output=True,
        text=True,
        env=env,
    )
    evidence = dict(
        line.split("=", 1) for line in first.stdout.splitlines() if "=" in line
    )
    run_dir = Path(tmpdir) / run_id
    assert evidence["RUN_ID"] == run_id
    assert evidence["EVID_SCOPE"] == "evidence-regression"
    assert Path(evidence["EVID"]) == run_dir
    assert evidence["EVID_CONTAINER"] == f"/work/evidence/{run_id}"
    assert (run_dir / ".evidence-run").is_file()
    assert (run_dir / "00_run_environment.env").is_file()
    assert (run_dir / "01_version_fingerprint.env").is_file()
    assert (Path(tmpdir) / ".latest-run").read_text(encoding="utf-8").strip() == run_id
    assert not (run_dir / ".write-test").exists()
    evidence_blob = "\n".join(
        path.read_text(encoding="utf-8", errors="replace")
        for path in run_dir.iterdir()
        if path.is_file()
    )
    assert "DO_NOT_RECORD_THIS_SECRET" not in evidence_blob

    duplicate = subprocess.run(
        [
            "bash",
            str(evidence_script),
            "--scope",
            "evidence-regression",
            "--run-id",
            run_id,
            "--machine",
        ],
        capture_output=True,
        text=True,
        env=env,
    )
    assert duplicate.returncode != 0, "existing Evidence RUN_ID was reused implicitly"

    rogue_id = "evidence-rogue-20000101-000000"
    (Path(tmpdir) / rogue_id).mkdir()
    rogue_reuse = subprocess.run(
        [
            "bash",
            str(evidence_script),
            "--scope",
            "evidence-rogue",
            "--run-id",
            rogue_id,
            "--reuse",
            "--machine",
        ],
        capture_output=True,
        text=True,
        env=env,
    )
    assert rogue_reuse.returncode != 0, "unmarked existing directory was accepted for Evidence reuse"

    subprocess.run(
        [
            "bash",
            str(evidence_script),
            "--scope",
            "evidence-regression",
            "--run-id",
            run_id,
            "--reuse",
            "--machine",
        ],
        check=True,
        capture_output=True,
        text=True,
        env=env,
    )

    traversal = subprocess.run(
        [
            "bash",
            str(evidence_script),
            "--scope",
            "evidence-regression",
            "--run-id",
            "../escape",
            "--machine",
        ],
        capture_output=True,
        text=True,
        env=env,
    )
    assert traversal.returncode != 0, "Evidence RUN_ID traversal was accepted"

    shell_run_id = "evidence-shell-20000101-000000"
    shell_mode = subprocess.run(
        [
            "bash",
            str(evidence_script),
            "--scope",
            "evidence-shell",
            "--run-id",
            shell_run_id,
            "--shell",
        ],
        check=True,
        capture_output=True,
        text=True,
        env=env,
    )
    assert f"export RUN_ID={shell_run_id}" in shell_mode.stdout
    assert "export EVID=" in shell_mode.stdout

enter_container_text = (ROOT / "scripts/enter-container.sh").read_text(encoding="utf-8")
for token in ["--evidence-scope", "init_evidence_run", 'EVID_ROOT=/work/evidence', 'EVID_CONTAINER']:
    assert token in enter_container_text, f"Evidence propagation token missing: {token}"
status_text = (ROOT / "scripts/status.sh").read_text(encoding="utf-8")
assert 'artifacts/evidence/.latest-run' in status_text
print("evidence initialization regression validation: PASS")

knowledge_index = yaml.safe_load(
    (ROOT / "copilot-knowledge/knowledge-index.yaml").read_text(encoding="utf-8")
)
assert str(knowledge_index["package_version"]) == package_version
assert "P2のEvidence初期化共通化" in (ROOT / "README.md").read_text(encoding="utf-8")
assert "--evidence-scope" in (ROOT / "scripts/README.md").read_text(encoding="utf-8")
assert knowledge_index["entrypoints"]["validation"] == "make validate"
assert knowledge_index["entrypoints"]["environment_fingerprint"] == "scripts/version-fingerprint.sh --machine"
assert knowledge_index["entrypoints"]["evidence_init"] == "scripts/init-evidence.sh --scope <scope> --machine"
assert "walkthrough_operator_isolation" in knowledge_index["critical_invariants"]
assert "environment_identity_is_fingerprinted" in knowledge_index["critical_invariants"]
assert "evidence_runs_are_isolated_and_preflighted" in knowledge_index["critical_invariants"]

init_dirs = (ROOT / "scripts/init-directories.sh").read_text(encoding="utf-8")
assert 'PACKAGE_VERSION="$(<"${PROJECT_ROOT}/VERSION")"' in init_dirs
for ineffective in ["USERNAME=yocto", "POKY_BRANCH=scarthgap"]:
    assert ineffective not in init_dirs, f"ineffective generated .env key remains: {ineffective}"

qemu_init = (ROOT / "scripts/init-build-qemu.sh").read_text(encoding="utf-8")
for token in [
    "BUILD_PROFILE",
    "build_profile_default_dir",
    "build_profile_template",
    "/opt/yocto-env/scripts/render-build-profile.py",
    "/opt/yocto-env/scripts/verify-build-profile.py",
]:
    assert token in qemu_init, f"qemu Build Profile token missing: {token}"

qemu_profile = (ROOT / "config/local.conf.managed").read_text(encoding="utf-8")
l2a_systemd_profile = (ROOT / "config/local.conf.l2a-systemd.managed").read_text(encoding="utf-8")
for token in ['# BUILD_PROFILE = "qemu-default"', 'MACHINE ??= "qemux86-64"', 'DL_DIR ?= "/cache/downloads"', 'SSTATE_DIR ?= "/cache/sstate-cache"']:
    assert token in qemu_profile, f"qemu-default profile token missing: {token}"
for token in ['# BUILD_PROFILE = "l2a-systemd"', 'INIT_MANAGER = "systemd"', 'MACHINE ??= "qemux86-64"']:
    assert token in l2a_systemd_profile, f"l2a-systemd profile token missing: {token}"
assert 'INIT_MANAGER = "systemd"' not in qemu_profile

profile_lib = (ROOT / "scripts/lib.sh").read_text(encoding="utf-8")
for token in ["qemu-default", "l2a-systemd", "/work/build-qemu", "/work/build-l2a-live", "local.conf.l2a-systemd.managed"]:
    assert token in profile_lib, f"Build Profile mapping missing: {token}"


# Build Profile renderer regression: legacy/current managed blocks are replaced,
# user-owned local.conf lines are preserved, and profile switches do not leak
# INIT_MANAGER from l2a-systemd back into qemu-default.
with tempfile.TemporaryDirectory() as tmpdir:
    tmp = Path(tmpdir)
    local_conf = tmp / "local.conf"
    local_conf.write_text(
        'CONF_VERSION = "2"\n'
        'BB_NUMBER_THREADS = "4"\n\n'
        '# BEGIN yocto-docker-env qemux86-64 managed block\n'
        'MACHINE ??= "old-machine"\n'
        'DL_DIR ?= "/old/downloads"\n'
        '# END yocto-docker-env qemux86-64 managed block\n',
        encoding="utf-8",
    )
    renderer = ROOT / "scripts/render-build-profile.py"
    subprocess.run(
        [
            sys.executable, str(renderer),
            "--local-conf", str(local_conf),
            "--template", str(ROOT / "config/local.conf.managed"),
            "--machine", "qemux86-64",
            "--profile", "qemu-default",
        ],
        check=True,
    )
    first = local_conf.read_text(encoding="utf-8")
    assert '# BUILD_PROFILE = "qemu-default"' in first
    assert 'BB_NUMBER_THREADS = "4"' in first
    assert "/old/downloads" not in first

    subprocess.run(
        [
            sys.executable, str(renderer),
            "--local-conf", str(local_conf),
            "--template", str(ROOT / "config/local.conf.l2a-systemd.managed"),
            "--machine", "qemux86-64",
            "--profile", "l2a-systemd",
        ],
        check=True,
    )
    second = local_conf.read_text(encoding="utf-8")
    assert second.count('# BUILD_PROFILE = "l2a-systemd"') == 1
    assert '# BUILD_PROFILE = "qemu-default"' not in second
    assert 'INIT_MANAGER = "systemd"' in second
    assert 'BB_NUMBER_THREADS = "4"' in second

    subprocess.run(
        [
            sys.executable, str(renderer),
            "--local-conf", str(local_conf),
            "--template", str(ROOT / "config/local.conf.managed"),
            "--machine", "qemux86-64",
            "--profile", "qemu-default",
        ],
        check=True,
    )
    third = local_conf.read_text(encoding="utf-8")
    assert third.count('# BUILD_PROFILE = "qemu-default"') == 1
    assert '# BUILD_PROFILE = "l2a-systemd"' not in third
    assert 'INIT_MANAGER = "systemd"' not in third
    assert 'BB_NUMBER_THREADS = "4"' in third
print("Build Profile render/switch regression validation: PASS")

# Effective-profile verifier regression with a fake bitbake executable.
with tempfile.TemporaryDirectory() as tmpdir:
    tmp = Path(tmpdir)
    fake_bitbake = tmp / "bitbake"
    local_conf = tmp / "local.conf"
    local_conf.write_text('# BUILD_PROFILE = "l2a-systemd"\n', encoding="utf-8")
    fake_bitbake.write_text(
        '#!/usr/bin/env bash\n'
        'printf \'MACHINE="qemux86-64"\\n\'\n'
        'printf \'INIT_MANAGER="systemd"\\n\'\n'
        'printf \'DISTRO_FEATURES="ipv4 systemd usrmerge"\\n\'\n',
        encoding="utf-8",
    )
    fake_bitbake.chmod(0o755)
    env = os.environ.copy()
    env["PATH"] = f"{tmp}:{env['PATH']}"
    verifier = ROOT / "scripts/verify-build-profile.py"
    subprocess.run(
        [
            sys.executable, str(verifier), "--profile", "l2a-systemd",
            "--local-conf", str(local_conf), "--machine", "qemux86-64",
        ],
        check=True,
        env=env,
        capture_output=True,
        text=True,
    )
    subprocess.run(
        [
            sys.executable, str(verifier), "--profile", "auto",
            "--local-conf", str(local_conf), "--machine", "qemux86-64",
        ],
        check=True,
        env=env,
        capture_output=True,
        text=True,
    )

    fake_bitbake.write_text(
        '#!/usr/bin/env bash\n'
        'printf \'MACHINE="qemux86-64"\\n\'\n'
        'printf \'INIT_MANAGER="none"\\n\'\n'
        'printf \'DISTRO_FEATURES="ipv4"\\n\'\n',
        encoding="utf-8",
    )
    failed = subprocess.run(
        [
            sys.executable, str(verifier), "--profile", "l2a-systemd",
            "--local-conf", str(local_conf), "--machine", "qemux86-64",
        ],
        check=False,
        env=env,
        capture_output=True,
        text=True,
    )
    assert failed.returncode != 0, "l2a-systemd verifier accepted a non-systemd environment"
print("l2a-systemd effective preflight regression validation: PASS")

validate_package = (ROOT / "scripts/validate-package.sh").read_text(encoding="utf-8")
assert 'HOST_PYTHON="$(resolve_host_python)"' in validate_package
assert 'verify_host_python 1' in validate_package
assert '"${HOST_PYTHON}" "${PROJECT_ROOT}/tests/test_layout.py"' in validate_package
assert "python3 -c 'import yaml'" not in validate_package


# Host Python selection must not be affected by a pyenv/PATH shim. Ubuntu/WSL
# defaults to /usr/bin/python3; explicit YOCTO_HOST_PYTHON is the only override.
lib_sh = ROOT / "scripts/lib.sh"
verify_host_python_script = ROOT / "scripts/verify-host-python.sh"
assert "resolve_host_python()" in lib_sh.read_text(encoding="utf-8")
assert "YOCTO_HOST_PYTHON" in lib_sh.read_text(encoding="utf-8")
assert "/usr/bin/python3" in lib_sh.read_text(encoding="utf-8")
with tempfile.TemporaryDirectory() as tmpdir:
    fakebin = Path(tmpdir) / "bin"
    fakebin.mkdir()
    fake_python = fakebin / "python3"
    fake_python.write_text(
        "#!/usr/bin/env bash\nprintf 'FAKE-PYENV-SHIM\\n' >&2\nexit 99\n",
        encoding="utf-8",
    )
    fake_python.chmod(0o755)
    env = os.environ.copy()
    env.pop("YOCTO_HOST_PYTHON", None)
    env["PATH"] = f"{fakebin}:{env['PATH']}"
    resolved = subprocess.run(
        ["bash", "-c", f'source "{lib_sh}"; resolve_host_python'],
        check=True,
        env=env,
        capture_output=True,
        text=True,
    ).stdout.strip()
    if Path("/usr/bin/python3").exists():
        assert resolved == "/usr/bin/python3", (
            f"PATH shim changed default Host Python selection: {resolved}"
        )

# The explicit override must use exactly the requested interpreter and is the
# supported path for venv/pyenv users who intentionally do not use system Python.
env = os.environ.copy()
env["YOCTO_HOST_PYTHON"] = sys.executable
verified = subprocess.run(
    ["bash", str(verify_host_python_script)],
    check=True,
    env=env,
    capture_output=True,
    text=True,
)
assert "Host Python verification: PASS" in verified.stdout
assert str(Path(sys.executable).resolve()) in verified.stdout
print("deterministic Host Python selection regression validation: PASS")

prepare = (ROOT / "scripts/prepare-walkthrough-run.sh").read_text(encoding="utf-8")
assert "xargs -0 -r sha256sum" in prepare
assert 'HOST_PYTHON="$(resolve_host_python)"' in prepare
assert '"${HOST_PYTHON}" - "${ENV_FILE}"' in prepare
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

# Shell validation is deliberately allowlisted to repository-owned sources.
# Runtime/build trees can contain upstream files named *.sh that are Perl, Tcl,
# test fixtures, non-executable profile fragments, or generated artifacts.
# Scanning ROOT.rglob("*.sh") would therefore produce false failures and can
# make validation time grow with the Yocto build tree.
def repository_shell_scripts() -> list[Path]:
    return [ROOT / "setup.sh", *sorted((ROOT / "scripts").rglob("*.sh"))]


repo_shell_scripts = repository_shell_scripts()
assert repo_shell_scripts, "repository shell allowlist is empty"
for path in repo_shell_scripts:
    rel = path.relative_to(ROOT)
    assert rel == Path("setup.sh") or rel.parts[0] == "scripts", (
        f"shell allowlist escaped repository-owned roots: {rel}"
    )
    assert os.access(path, os.X_OK), f"not executable: {rel}"
    assert b"\r\n" not in path.read_bytes(), f"CRLF detected: {rel}"
    subprocess.run(["bash", "-n", str(path)], check=True)

# Regression guard: validate-package.sh must not recursively scan PROJECT_ROOT.
validate_package_text = (ROOT / "scripts/validate-package.sh").read_text(encoding="utf-8")
assert 'find "${PROJECT_ROOT}/scripts"' in validate_package_text
assert "find \"${PROJECT_ROOT}\" -type f -name '*.sh'" not in validate_package_text
for runtime_root in ["workspace", "cache", "artifacts", "walkthrough/runs"]:
    assert not any(
        p == ROOT / runtime_root or (ROOT / runtime_root) in p.parents
        for p in repo_shell_scripts
    ), f"runtime tree leaked into shell validation scope: {runtime_root}"

# Repository-owned Python helpers must compile.
for path in sorted((ROOT / "scripts").glob("*.py")):
    subprocess.run([sys.executable, "-m", "py_compile", str(path)], check=True)
print("script Python syntax validation: PASS")

# A host-side single-quoted `bash -lc` payload cannot contain another single
# quote: shell parsing would silently remove it before the container sees the
# Python or shell source.
for path in repo_shell_scripts:
    script_text = path.read_text(encoding="utf-8")
    if "bash -lc '" in script_text:
        payload = script_text.split("bash -lc '", 1)[1].rsplit("\n'", 1)[0]
        assert "'" not in payload, f"single quote inside bash -lc payload: {path.relative_to(ROOT)}"

# oe-init-build-env must be sourced with nounset disabled.
env_scripts = [
    "scripts/init-build-qemu.sh",
    "scripts/verify-build-profile.sh",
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

build_qemu = (ROOT / "scripts/build-qemu.sh").read_text(encoding="utf-8")
for token in ["verify-build-profile.py", "--profile auto", "--local-conf"]:
    assert token in build_qemu, f"build-qemu profile preflight missing: {token}"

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
for token in ["--with-rpi4", "--all-layers", "--qemu-profile", "l2a-systemd", "clone-meta-raspberrypi.sh", "init-build-rpi4.sh"]:
    assert token in setup



# Every Markdown note under docs/ must have a numeric filename prefix and the
# same number at the start of its H1 title.
doc_markdown = sorted((ROOT / "docs/canonical").glob("[0-9][0-9]_*.md"))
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
moc = (ROOT / "docs/canonical/00_MOC.md").read_text(encoding="utf-8")
script_reference = (ROOT / "docs/canonical/06_SCRIPTS_REFERENCE.md").read_text(encoding="utf-8")
for token in ["01_QUICKSTART.md", "02_WORKFLOWS.md", "06_SCRIPTS_REFERENCE.md", "04_ARCHITECTURE.md", "09_TROUBLESHOOTING.md", "../../copilot-knowledge/00_MOC.md"]:
    assert token in moc, f"MOC navigation missing: {token}"
for script_path in sorted((ROOT / "scripts").glob("*.sh")):
    if script_path.name == "lib.sh":
        assert script_path.name in script_reference
    else:
        assert script_path.name in script_reference, f"script documentation missing: {script_path.name}"
print("documentation MOC validation: PASS")
print("script reference coverage validation: PASS")
assert (ROOT / "docs/history/2026-07/audit/2026-07-16_v1.0.3_audit.md").is_file()
assert (ROOT / "docs/history/2026-07/release/2026-07-20_release_notes_v1.1.7.md").is_file()
assert "docs/canonical/" in (ROOT / "README.md").read_text(encoding="utf-8")
assert "Static validation" in (ROOT / ".github/workflows/static-validation.yml").read_text(encoding="utf-8")
print("GitHub publication layout validation: PASS")

# Resolve local Markdown links. Ignore URL links and pure anchors.
markdown_link = re.compile(r"\[[^\]]+\]\(([^)]+)\)")
for markdown_path in [
    ROOT / "README.md",
    ROOT / "AGENTS.md",
    ROOT / "CONTRIBUTING.md",
    ROOT / "SECURITY.md",
    ROOT / ".github/copilot-instructions.md",
    *sorted((ROOT / ".github/instructions").glob("*.md")),
    *sorted((ROOT / "docs").rglob("*.md")),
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
