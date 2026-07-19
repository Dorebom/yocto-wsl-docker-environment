.PHONY: setup setup-rpi4 verify verify-host-python fingerprint evidence-init start stop enter status build-qemu run-qemu build-rpi4 \
        init-l2a-systemd verify-l2a-systemd build-walkthrough start-walkthrough enter-walkthrough stop-walkthrough validate

setup:
	./setup.sh

setup-rpi4:
	./setup.sh --with-rpi4

verify:
	./scripts/verify-host.sh qemu
	./scripts/verify-container.sh

verify-host-python:
	./scripts/verify-host-python.sh

fingerprint:
	./scripts/version-fingerprint.sh

evidence-init:
	./scripts/init-evidence.sh --scope manual

start:
	./scripts/start-container.sh

stop:
	./scripts/stop-container.sh

enter:
	./scripts/enter-container.sh

status:
	./scripts/status.sh

build-qemu:
	./scripts/build-qemu.sh core-image-minimal

run-qemu:
	./scripts/run-qemu.sh

init-l2a-systemd:
	./scripts/init-build-l2a-systemd.sh

verify-l2a-systemd:
	BUILD_PROFILE=l2a-systemd BUILD_DIR=/work/build-l2a-live ./scripts/verify-build-profile.sh

build-rpi4:
	./scripts/build-rpi4.sh core-image-minimal

build-walkthrough:
	./scripts/build-walkthrough-container.sh

start-walkthrough:
	./scripts/start-walkthrough-operator.sh

enter-walkthrough:
	./scripts/enter-walkthrough-operator.sh

stop-walkthrough:
	./scripts/stop-walkthrough-operator.sh

validate:
	./scripts/validate-package.sh
