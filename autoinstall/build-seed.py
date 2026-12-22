"""Render autoinstall/user-data.tmpl into build/user-data and build/meta-data.

Values come from autoinstall/local.env; environment variables override it, e.g.
`make seed DISK=/dev/vda` for a VM test.
"""
import base64
import json
import os
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "build"

DEFAULTS = {
    "USERNAME": "hazimani",
    "HOSTNAME": "haz-laptop",
    "TIMEZONE": "Europe/Paris",
    "DISK": "/dev/nvme0n1",
}
REQUIRED = ["REPO_URL", "PASSWORD", "LUKS_PASSPHRASE"]


def read_env(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    if not path.exists():
        return values
    for line in path.read_text().splitlines():
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            key, _, value = line.partition("=")
            values[key.strip()] = value.strip()
    return values


def main() -> int:
    cfg = {**DEFAULTS, **read_env(HERE / "local.env")}
    cfg.update({k: v for k, v in os.environ.items() if k in {*DEFAULTS, *REQUIRED}})
    missing = [k for k in REQUIRED if not cfg.get(k)]
    if missing or "CHANGE-ME" in cfg.get("REPO_URL", ""):
        print(f"Set in autoinstall/local.env: {', '.join(missing) or 'REPO_URL'}", file=sys.stderr)
        return 1

    password_hash = subprocess.run(
        ["openssl", "passwd", "-6", "-stdin"],
        input=cfg["PASSWORD"], capture_output=True, text=True, check=True,
    ).stdout.strip()

    def b64(path: str) -> str:
        return base64.b64encode((HERE / path).read_bytes()).decode()

    # JSON strings are valid YAML, so json.dumps quotes every value safely.
    values = {
        "TIMEZONE": json.dumps(cfg["TIMEZONE"]),
        "HOSTNAME": json.dumps(cfg["HOSTNAME"]),
        "USERNAME": json.dumps(cfg["USERNAME"]),
        "PASSWORD_HASH": json.dumps(password_hash),
        "LUKS_PASSPHRASE": json.dumps(cfg["LUKS_PASSPHRASE"]),
        "FIRSTBOOT_B64": b64("firstboot.sh"),
        "SERVICE_B64": b64("workstation-firstboot.service"),
        "USERNAME_RAW": cfg["USERNAME"],
        "REPO_URL_RAW": cfg["REPO_URL"],
        "DISK": cfg["DISK"],
    }
    text = (HERE / "user-data.tmpl").read_text()
    for key, value in values.items():
        text = text.replace(f"@@{key}@@", value)

    try:
        import yaml
        yaml.safe_load(text)
    except ImportError:
        pass

    OUT.mkdir(exist_ok=True)
    (OUT / "user-data").write_text(text)
    (OUT / "user-data").chmod(0o600)
    (OUT / "meta-data").write_text("")
    print(f"Wrote {OUT}/user-data for {cfg['USERNAME']}@{cfg['HOSTNAME']} on {cfg['DISK']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
