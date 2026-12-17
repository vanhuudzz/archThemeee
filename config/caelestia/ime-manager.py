#!/usr/bin/env python3
"""Fcitx5 + Bamboo Vietnamese IME manager for Caelestia bar module."""

import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

CONFIG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
BAMBOO_CONF = CONFIG_HOME / "fcitx5" / "conf" / "bamboo.conf"


def read_bamboo_method() -> str:
    if BAMBOO_CONF.exists():
        text = BAMBOO_CONF.read_text(encoding="utf-8", errors="ignore")
        m = re.search(r"^\s*InputMethod\s*=\s*(.+)$", text, re.MULTILINE)
        if m:
            return m.group(1).strip()
    return "Telex"


def write_bamboo_method(method: str) -> None:
    BAMBOO_CONF.parent.mkdir(parents=True, exist_ok=True)
    if BAMBOO_CONF.exists():
        text = BAMBOO_CONF.read_text(encoding="utf-8", errors="ignore")
        if re.search(r"^\s*InputMethod\s*=", text, re.MULTILINE):
            text = re.sub(r"^\s*InputMethod\s*=.*$", f"InputMethod={method}", text, count=1, flags=re.MULTILINE)
        else:
            sep = "" if (not text or text.endswith("\n")) else "\n"
            text = f"{text}{sep}InputMethod={method}\n"
        BAMBOO_CONF.write_text(text, encoding="utf-8")
    else:
        BAMBOO_CONF.write_text(
            f"InputMethod={method}\nOutputCharset=Unicode\nSpellCheck=True\nAutoNonVnRestore=True\nFreeMarking=True\n",
            encoding="utf-8",
        )


def query_im() -> tuple[bool, str]:
    proc = subprocess.run(["fcitx5-remote", "-n"], capture_output=True, text=True)
    if proc.returncode != 0:
        return False, ""
    return True, proc.stdout.strip()


def ensure_running() -> bool:
    ok, _ = query_im()
    if ok:
        return True
    subprocess.Popen(["fcitx5", "-d"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(10):
        time.sleep(0.15)
        ok, _ = query_im()
        if ok:
            return True
    return False


def get_status() -> dict:
    running, im = query_im()
    is_vi = im == "bamboo" or im == "unikey"
    return {
        "running": running,
        "im": im or "keyboard-us",
        "isVi": is_vi,
        "shortLabel": "VI" if is_vi else "EN",
        "method": read_bamboo_method(),
    }


def main() -> None:
    cmd = sys.argv[1] if len(sys.argv) > 1 else "status"
    if cmd == "status":
        print(json.dumps(get_status()))
    elif cmd == "toggle":
        if ensure_running():
            subprocess.run(["fcitx5-remote", "-t"], check=False)
        print(json.dumps(get_status()))
    elif cmd == "set" and len(sys.argv) > 2:
        target = sys.argv[2]
        if ensure_running():
            subprocess.run(["fcitx5-remote", "-s", target], check=False)
        print(json.dumps(get_status()))
    elif cmd == "method" and len(sys.argv) > 2:
        method = sys.argv[2]
        write_bamboo_method(method)
        if ensure_running():
            subprocess.run(["fcitx5-remote", "-r"], check=False)
            time.sleep(0.1)
            subprocess.run(["fcitx5-remote", "-s", "bamboo"], check=False)
        print(json.dumps(get_status()))
    else:
        print(json.dumps(get_status()))


if __name__ == "__main__":
    main()
