#!/usr/bin/env bash
# Runs once as root on the first boot of the installed system (see workstation-firstboot.service).
# Clones the repo and applies the playbook as the normal user. Log: /var/log/workstation-firstboot.log
set -euo pipefail
exec >>/var/log/workstation-firstboot.log 2>&1
echo "== $(date -Is) first boot setup"

# shellcheck source=/dev/null
. /etc/workstation-firstboot.env
SUDOERS=/etc/sudoers.d/99-workstation-firstboot
trap 'rm -f "$SUDOERS"' EXIT

# Wait up to 10 minutes for the network (wifi needs you to connect from the desktop).
for _ in $(seq 1 60); do
  curl -fsS --max-time 5 -o /dev/null https://github.com && break
  sleep 10
done

apt-get -o DPkg::Lock::Timeout=600 update
apt-get -o DPkg::Lock::Timeout=600 install -y git

HOME_DIR=$(getent passwd "$WS_USER" | cut -d: -f6)
if [ ! -d "$HOME_DIR/workstation-ansible" ]; then
  runuser -l "$WS_USER" -c "git clone '$WS_REPO' ~/workstation-ansible"
fi

# Temporary passwordless sudo so the playbook can run unattended. Removed on exit.
printf '%s ALL=(ALL) NOPASSWD:ALL\n' "$WS_USER" > "$SUDOERS"
chmod 0440 "$SUDOERS"

runuser -l "$WS_USER" -c 'cd ~/workstation-ansible && ./bootstrap.sh'

touch /var/lib/workstation-firstboot.done
echo "== $(date -Is) done"
