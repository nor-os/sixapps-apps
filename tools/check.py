#!/usr/bin/env python3
"""Checks that the versions agree. check.py --set APP X.Y.Z raises one first; --registry also looks for the images."""
import json
import re
import sys
import urllib.request
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]
REGISTRY = "registry.sixapps.tech"
APPS = ("sixconnect", "sixshare", "sixinfra")


def raise_version(app, version):
    if app not in APPS or not re.fullmatch(r"\d+\.\d+\.\d+", version):
        sys.exit("check.py --set sixconnect|sixshare|sixinfra X.Y.Z")
    for path in (ROOT / app / "Dockerfile", ROOT / "truenas" / f"{app}.yaml", ROOT / "truenas/README.md"):
        path.write_text(re.sub(rf"({re.escape(REGISTRY)}/{app}):[\d.]+", rf"\1:{version}", path.read_text()))
    config = ROOT / app / "config.yaml"
    config.write_text(re.sub(r'(?m)^version: .*$', f'version: "{version}"', config.read_text()))


def check(app, registry):
    config = yaml.safe_load((ROOT / app / "config.yaml").read_text())
    version = config["version"]
    # A suffix such as 1.2.3-1 is a change to the app here with the same image.
    image = f"{REGISTRY}/{app}:{version.split('-')[0]}"
    assert config["slug"] == app
    assert (ROOT / app / "Dockerfile").read_text().startswith(f"FROM {image}\n"), f"{app}/Dockerfile is not {image}"
    compose = yaml.safe_load((ROOT / "truenas" / f"{app}.yaml").read_text())
    ours = {s["image"] for s in compose["services"].values() if s["image"].startswith(REGISTRY)}
    assert ours == {image}, f"truenas/{app}.yaml has {ours}"
    assert f"## {version}\n" in (ROOT / app / "CHANGELOG.md").read_text(), f"{app}/CHANGELOG.md lacks {version}"
    texts = yaml.safe_load((ROOT / app / "translations/en.yaml").read_text())
    assert set(texts["configuration"]) == set(config["schema"]) and set(texts["network"]) == set(config["ports"])
    if registry:
        with urllib.request.urlopen(f"https://{REGISTRY}/v2/{app}/tags/list", timeout=15) as reply:
            assert version.split("-")[0] in json.load(reply)["tags"], f"{image} is not public"
    print("[OK]", app, version)


if __name__ == "__main__":
    args = sys.argv[1:]
    if args[:1] == ["--set"]:
        raise_version(*args[1:3])
        args = args[3:]
    for app in APPS:
        check(app, "--registry" in args)
