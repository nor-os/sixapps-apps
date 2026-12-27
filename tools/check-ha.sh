#!/usr/bin/env bash
# On a Docker host: checks the app files with the code of Home Assistant's Supervisor itself.
set -euo pipefail
cd "$(dirname "$0")/.."
docker run --rm -i -v "$PWD:/repo:ro" python:3.14-slim bash -s <<'S'
set -euo pipefail
{ apt-get update && apt-get install -y --no-install-recommends git gcc libc6-dev; git clone -q --depth 1 https://github.com/home-assistant/supervisor /s
  cd /s; pip install -q --root-user-action=ignore -r requirements.txt; } >/tmp/log 2>&1 || { tail -30 /tmp/log; exit 1; }
cd /s; git log -1 --format='Supervisor %h %cs'
python3 - <<'P'
import importlib, logging, pathlib, yaml
logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
for part in ("apps", "addons"):
    try: v = importlib.import_module(f"supervisor.{part}.validate"); break
    except ModuleNotFoundError as e:
        if not e.name.startswith("supervisor"): raise
schema = getattr(v, "SCHEMA_APP_CONFIG", None) or v.SCHEMA_ADDON_CONFIG
for f in sorted(pathlib.Path("/repo").glob("*/config.yaml")):
    raw = yaml.safe_load(f.read_text()); out = schema(dict(raw))
    lost = set(raw) - set(out)
    assert not lost, (f, lost)
    print("[OK]", f.parent.name, out["version"])
from supervisor.store.validate import SCHEMA_REPOSITORY_CONFIG as r
r(yaml.safe_load(open("/repo/repository.yaml"))); print("[OK] repository.yaml")
P
S
