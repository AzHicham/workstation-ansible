# workstation-ansible

Sets up my Ubuntu 26.04 laptop: apt packages, third-party repos, zsh, tmux, alacritty and Rust.

## Use it

On a fresh install:

```bash
git clone <this repo> && cd workstation-ansible
./bootstrap.sh
```

The script installs Ansible and runs the playbook. It asks for your sudo password once.
`make check` shows what would change without changing anything.

## Test it

```bash
make lint   # ansible-lint and syntax check
make test   # applies the playbook twice in a clean Ubuntu 26.04 container
```

The container has no systemd, so the `docker`, `snaps` and `debs` roles are not tested there.
CI runs both on every push and pull request, and once a week.

## Install Ubuntu unattended

`autoinstall/` answers the Ubuntu 26.04 installer's questions from a file: English, AZERTY keyboard,
Ubuntu Desktop (minimal), the NVIDIA driver, and one encrypted disk (EFI + `/boot` + one LUKS partition
with ext4 `/`). On the first boot a service clones this repo and runs the playbook, with no questions.

1. Copy `autoinstall/local.env.example` to `autoinstall/local.env` and fill it in. It is git-ignored.
2. `make seed` builds `build/seed.iso` (a disk labelled `cidata` holding the answers).
3. `make iso` downloads the Ubuntu 26.04.1 LTS desktop ISO and checks it. Write that ISO to one USB stick and `build/seed.iso` to a second one
   (`sudo dd if=build/seed.iso of=/dev/sdX`). Boot the first stick. At the GRUB menu press `e`, add
   `autoinstall` to the `linux` line, then `Ctrl+X`.
4. Use an Ethernet cable. After the first boot, follow progress with `tail -f /var/log/workstation-firstboot.log`.

**This wipes the disk in `DISK`.** Try it in a VM first: `make seed DISK=/dev/vda`, then `make vm`.

The LUKS passphrase sits on the seed stick in clear text, so use a temporary one and change it after the
install: `sudo cryptsetup luksChangeKey /dev/nvme0n1p3`. Wipe the seed stick afterwards.

## What is in it

| Role | What it does |
|---|---|
| `tmp_on_disk` | Masks `tmp.mount` so `/tmp` stays on the disk, not in RAM. |
| `apt_repos` | Adds Docker, Chrome, Bruno, Cursor, ChatGPT and Claude Desktop repos. |
| `packages` | Installs the package list from `group_vars/all.yml`. |
| `docker` | Starts Docker and adds you to the `docker` group. |
| `debs` | Installs k9s, GitKraken and the AWS VPN client from vendor `.deb` files. |
| `snaps` | Installs the snap apps. |
| `dotfiles` | Copies `.zshrc`, `.p10k.zsh`, `.tmux.conf` and the alacritty config. Creates empty `~/.aws/config` and `~/.kube/config` if you have none. |
| `fonts` | Installs the MesloLGS NF font files (alacritty and powerlevel10k need them). |
| `shell` | Sets zsh as login shell, installs oh-my-zsh, powerlevel10k and plugins. |
| `tmux` | Installs tpm and the plugins listed in `.tmux.conf`. |
| `cli_tools` | Installs kubectl, helm, flux, sops, yq, kubeconform and actionlint into `/usr/local/bin` from official releases. |
| `luks_perf` | On an encrypted install, turns on TRIM and skips the dm-crypt work queues (faster on NVMe). |
| `rust` | Installs the latest stable Rust with rustup, then cargo-binstall and the prebuilt cargo tools in `cargo_tools` (never compiled). |
| `user_tools` | Installs uv, bun, Claude Code, Zed, PathPicker (`fpp`) and the Python tools in `uv_tools` in your home directory. |
| `krew` | Installs krew and the kubectl plugins in `krew_plugins` (`ctx`, `ns`, `stern`). |

To add a package, edit `group_vars/all.yml` and run `make setup`.

## Secrets

No secrets are stored here. The apt signing keys in `roles/apt_repos/files/keyrings/` are public.

- `~/.secrets.env` is created from `secrets.env.example` with blank values. Fill them in by hand. `.zshenv` loads it.
- Private shell code goes in `~/.zshrc.local`, which `.zshrc` loads if it exists.
- SSH keys, GPG keys and cloud credentials are restored separately.

## Not covered

NVIDIA driver, pnpm, VPN clients, Lens and local databases.
