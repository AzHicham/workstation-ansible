#!/usr/bin/env bash
# Runs inside the Docker image. Applies the playbook twice: the second run must change nothing.
set -euo pipefail
cd /work

# docker, snaps and debs need systemd or snapd, which a container does not have.
TAGS=tmp_on_disk,apt_repos,packages,cli_tools,fonts,dotfiles,shell,tmux,rust,user_tools,krew
ARGS=(site.yml --tags "$TAGS" -e 'deb_urls=[]')

echo "== first run"
ansible-playbook "${ARGS[@]}"

echo "== second run (must be idempotent)"
ansible-playbook "${ARGS[@]}" | tee /work/second-run.log
if ! grep -E 'localhost +:' /work/second-run.log | grep -q 'changed=0'; then
  echo "FAIL: second run changed something" >&2
  exit 1
fi

echo "== smoke checks"
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$HOME/.bun/bin:$HOME/.krew/bin:$PATH"
for c in zsh tmux git kubectl helm flux sops yq alacritty bat fd zoxide zed slack prek cargo-nextest claude kubectl-krew kubectl-ctx kubectl-ns kubectl-stern jq rg pkg-config heaptrack kubeconform actionlint maturin ty fpp; do
  command -v "$c" >/dev/null || { echo "missing: $c" >&2; exit 1; }
done
rustc --version
uv --version
bun --version
test "$(readlink /etc/systemd/system/tmp.mount)" = /dev/null
fc-list | grep -q 'MesloLGS NF'
python3 -m venv /tmp/venv-check
pkg-config --exists openssl
test -z "$(kubectl config get-contexts -o name)"
test -f ~/.aws/config
echo "OK"
