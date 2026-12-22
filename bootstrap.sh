#!/usr/bin/env bash
# Run once on a fresh Ubuntu 26.04: installs Ansible, then applies the playbook.
# Asks for your sudo password, unless sudo is already passwordless (first-boot service).
set -euo pipefail
cd "$(dirname "$0")"
sudo apt-get -o DPkg::Lock::Timeout=600 update
sudo apt-get -o DPkg::Lock::Timeout=600 install -y ca-certificates curl gnupg git ansible python3-debian
if sudo -n true 2>/dev/null; then
  ask=()
else
  ask=(--ask-become-pass)
fi
ansible-playbook site.yml "${ask[@]}" "$@"
