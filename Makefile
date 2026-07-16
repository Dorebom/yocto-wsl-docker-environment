.PHONY: setup setup-rpi4 verify start stop enter status build-qemu run-qemu build-rpi4 \
        build-walkthrough start-walkthrough enter-walkthrough stop-walkthrough validate

setup:
	./setup.sh

setup-rpi4:
	./setup.sh --with-rpi4

verify:
	./scripts/verify-host.sh qemu
	./scripts/verify-container.sh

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
