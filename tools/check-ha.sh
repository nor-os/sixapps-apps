#!/usr/bin/env bash
# Checks the app files with the code of Home Assistant's Supervisor itself. Needs git, Python with venv and a C compiler.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd) dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
export UV_CACHE_DIR=$dir/cache UV_PYTHON_INSTALL_DIR=$dir/python
{ python3 -m venv "$dir/tool" && "$dir/tool/bin/pip" install -q uv
  git clone -q --depth 1 https://github.com/home-assistant/supervisor "$dir/s"
  "$dir/tool/bin/uv" venv -q --python 3.14 "$dir/v"
  VIRTUAL_ENV=$dir/v "$dir/tool/bin/uv" pip install -q -r "$dir/s/requirements.txt"; } >"$dir/log" 2>&1 || { tail -30 "$dir/log"; exit 1; }
cd "$dir/s"; git log -1 --format='Supervisor %h %cs'
REPO=$repo PYTHONPATH=$dir/s "$dir/v/bin/python" - <<'P'
import importlib, logging, os, pathlib, yaml
logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
repo = pathlib.Path(os.environ["REPO"])
for part in ("apps", "addons"):
    try: v = importlib.import_module(f"supervisor.{part}.validate"); break
    except ModuleNotFoundError as e:
        if not e.name.startswith("supervisor"): raise
schema = getattr(v, "SCHEMA_APP_CONFIG", None) or v.SCHEMA_ADDON_CONFIG
for f in sorted(repo.glob("*/config.yaml")):
    raw = yaml.safe_load(f.read_text()); out = schema(dict(raw))
    assert set(raw) <= set(out), (f, set(raw) - set(out))
    print("[OK]", f.parent.name, out["version"])
from supervisor.store.validate import SCHEMA_REPOSITORY_CONFIG as r
r(yaml.safe_load((repo / "repository.yaml").read_text())); print("[OK] repository.yaml")
P
