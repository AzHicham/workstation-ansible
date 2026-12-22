IMAGE ?= workstation-ansible-test
ISO   ?= $(HOME)/Downloads/ubuntu-26.04.1-desktop-amd64.iso

.PHONY: setup check image lint test iso seed vm
setup:  ## apply everything on this machine
	ansible-playbook site.yml --ask-become-pass
check:  ## dry run on this machine
	ansible-playbook site.yml --ask-become-pass --check --diff

image:
	docker build -t $(IMAGE) .
lint: image  ## ansible-lint + syntax check, in the container
	docker run --rm $(IMAGE) sh -c 'ansible-lint && ansible-playbook site.yml --syntax-check'
test: image  ## apply twice in a clean Ubuntu 26.04 container
	docker run --rm $(IMAGE) tests/container-test.sh

iso:  ## download the Ubuntu 26.04.1 LTS desktop ISO and verify its checksum
	mkdir -p $(dir $(ISO))
	curl -fL -o $(ISO) https://releases.ubuntu.com/26.04/$(notdir $(ISO))
	cd $(dir $(ISO)) && curl -fsS https://releases.ubuntu.com/26.04/SHA256SUMS | grep -F '*$(notdir $(ISO))' | sha256sum -c -

seed: image  ## build/seed.iso for the unattended installer (needs autoinstall/local.env)
	python3 -I autoinstall/build-seed.py
	docker run --rm -u $(shell id -u):$(shell id -g) -v $(CURDIR)/build:/build $(IMAGE) \
	  cloud-localds /build/seed.iso /build/user-data /build/meta-data

vm:  ## try the install in QEMU: make seed DISK=/dev/vda && make vm (type "autoinstall" at the GRUB prompt)
	test -f $(ISO) || { echo "Download the Ubuntu 26.04 desktop ISO to $(ISO)"; exit 1; }
	mkdir -p build
	test -f build/vm-disk.qcow2 || qemu-img create -f qcow2 build/vm-disk.qcow2 40G
	cp -n /usr/share/OVMF/OVMF_VARS_4M.fd build/OVMF_VARS.fd
	qemu-system-x86_64 -machine q35 $(if $(wildcard /dev/kvm),-enable-kvm -cpu host,) -m 8G -smp 4 \
	  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
	  -drive if=pflash,format=raw,file=build/OVMF_VARS.fd \
	  -drive file=build/vm-disk.qcow2,if=virtio \
	  -drive file=$(ISO),media=cdrom,readonly=on \
	  -drive file=build/seed.iso,media=cdrom,readonly=on \
	  -nic user -device virtio-vga -display gtk
