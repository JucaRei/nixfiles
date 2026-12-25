#!/usr/bin/env python3
"""Atualiza versões e hashes SHA-256 dos pacotes externos em pkgs/."""

import json
import pathlib
import re
import subprocess
import sys
import urllib.request

REPO_DIR = pathlib.Path(__file__).resolve().parent.parent
HEADERS = {"User-Agent": "nixfiles-update-pkgs/1.0"}


def fetch_json(url: str):
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=20) as resp:
        return json.loads(resp.read().decode("utf-8"))


def fetch_text(url: str) -> str:
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=20) as resp:
        return resp.read().decode("utf-8", errors="replace")


def prefetch_hash(url: str, unpack: bool = False) -> str:
    cmd = ["nix", "store", "prefetch-file", "--json"]
    if unpack:
        cmd.append("--unpack")
    cmd.append(url)
    res = subprocess.run(cmd, capture_output=True, text=True, check=True)
    return json.loads(res.stdout)["hash"]


def replace_field(content: str, pattern: str, replacement: str) -> str:
    new_content, count = re.subn(pattern, replacement, content, count=1, flags=re.MULTILINE)
    if count == 0:
        raise RuntimeError(f"Padrão não encontrado: {pattern}")
    return new_content


def update_antigravity_app() -> None:
    path = REPO_DIR / "pkgs/desktop/tools/antigravity-app/default.nix"
    content = path.read_text(encoding="utf-8")
    cur_ver = re.search(r'version\s*=\s*"([^"]+)"', content).group(1)
    cur_bid = re.search(r'buildId\s*=\s*"([^"]+)"', content).group(1)

    html = fetch_text("https://antigravity.google/download")
    match = re.search(r"antigravity-hub/([0-9.]+)-([0-9]+)/", html)
    if not match:
        print("⚠️  antigravity-app: não foi possível detectar versão na página /download")
        return

    new_ver, new_bid = match.group(1), match.group(2)
    if (new_ver, new_bid) == (cur_ver, cur_bid):
        print(f"✅ antigravity-app já está na versão {cur_ver}-{cur_bid}")
        return

    url = f"https://storage.googleapis.com/antigravity-public/antigravity-hub/{new_ver}-{new_bid}/linux-x64/Antigravity.tar.gz"
    new_hash = prefetch_hash(url)
    content = replace_field(content, r'(version\s*=\s*)"[^"]+"', rf'\1"{new_ver}"')
    content = replace_field(content, r'(buildId\s*=\s*)"[^"]+"', rf'\1"{new_bid}"')
    content = replace_field(content, r'(hash\s*=\s*)"[^"]+"', rf'\1"{new_hash}"')
    path.write_text(content, encoding="utf-8")
    print(f"⬆️  antigravity-app: {cur_ver}-{cur_bid} -> {new_ver}-{new_bid}")


def update_mdhero() -> None:
    path = REPO_DIR / "pkgs/desktop/tools/mdhero/default.nix"
    content = path.read_text(encoding="utf-8")
    cur_ver = re.search(r'version\s*=\s*"([^"]+)"', content).group(1)

    rel = fetch_json("https://api.github.com/repos/vaibhav-kakde-in/mdhero/releases/latest")
    new_ver = rel["tag_name"].lstrip("v")
    if new_ver == cur_ver:
        print(f"✅ mdhero já está na versão {cur_ver}")
        return

    url = f"https://github.com/vaibhav-kakde-in/mdhero/releases/download/v{new_ver}/MDHero_{new_ver}_amd64.deb"
    new_hash = prefetch_hash(url)
    content = replace_field(content, r'(version\s*=\s*)"[^"]+"', rf'\1"{new_ver}"')
    content = replace_field(content, r'(hash\s*=\s*)"[^"]+"', rf'\1"{new_hash}"')
    path.write_text(content, encoding="utf-8")
    print(f"⬆️  mdhero: {cur_ver} -> {new_ver}")


def main() -> int:
    for updater in (update_antigravity_app, update_mdhero):
        try:
            updater()
        except Exception as exc:
            print(f"❌ Erro em {updater.__name__}: {exc}", file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
