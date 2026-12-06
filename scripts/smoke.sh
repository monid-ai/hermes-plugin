#!/usr/bin/env bash
# Tier-1 smoke test: doctor and validate the plugin, then install it into a scratch Hermes home.
# No credentials and no network calls to Monid. Needs `hermes` on PATH.
# Usage: scripts/smoke.sh [plugin-dir]   (default: repository root)
set -euo pipefail

PLUGIN_DIR=$(cd "${1:-$(dirname "$0")/..}" && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export HERMES_HOME="$WORK/home" NO_COLOR=1
mkdir -p "$HERMES_HOME"

echo "== hermes $(hermes --version 2>/dev/null | head -1)"

echo "== doctor --ci (runtime contracts)"
hermes plugins doctor "$PLUGIN_DIR" --ci

echo "== validate (the catalog CI gate)"
hermes plugins validate "$PLUGIN_DIR" --install-deps --json > "$WORK/validate.json"
python3 - "$WORK/validate.json" <<'PY'
import json, sys
report = json.load(open(sys.argv[1]))
failed = [c["name"] for c in report["checks"] if not c["ok"]]
assert report["ok"] and not failed, f"validate failed: {failed}"
assert not report["warnings"], f"validate warnings: {report['warnings']}"
scan = next(c for c in report["checks"] if c["name"] == "security scan")
assert scan["detail"].startswith("safe"), f"security scan: {scan['detail']}"
print(f"ok: {len(report['checks'])} checks, scan {scan['detail']}")
PY

echo "== install from a git snapshot of the working tree (same path as a catalog install)"
SNAP="$WORK/snapshot"
mkdir -p "$SNAP"
tar -C "$PLUGIN_DIR" --exclude=.git -cf - . | tar -C "$SNAP" -xf -
git -C "$SNAP" init -q
git -C "$SNAP" add -A
git -C "$SNAP" -c user.name=smoke -c user.email=smoke@localhost commit -qm snapshot
hermes plugins install "file://$SNAP" --enable --yes-deps > "$WORK/install.log" 2>&1 || { cat "$WORK/install.log"; exit 1; }

echo "== loaded plugin and skill"
python3 - "$PLUGIN_DIR" <<'PY'
import sys
from pathlib import Path
from hermes_cli.plugins import discover_plugins, get_plugin_manager

repo = Path(sys.argv[1])
discover_plugins()
manager = get_plugin_manager()
entry = next((p for p in manager.list_plugins() if p["name"] == "monid"), None)
assert entry, "plugin monid not discovered"
assert entry["enabled"] and not entry["error"], f"plugin not enabled: {entry}"
expected = next(l.split(":", 1)[1].strip() for l in (repo / "plugin.yaml").read_text().splitlines()
                if l.startswith("version:"))
assert entry["version"] == expected, f"version {entry['version']} != plugin.yaml {expected}"
assert (entry["tools"], entry["hooks"], entry["middleware"]) == (0, 0, 0), f"unexpected capabilities: {entry}"
skill = manager.find_plugin_skill("monid:monid")
assert skill, "skill monid:monid not registered"
assert Path(skill).read_bytes() == (repo / "skills/monid/SKILL.md").read_bytes(), "installed skill differs from repo"
print(f"ok: monid {entry['version']} enabled, skill monid:monid -> {skill}")
PY
echo "PASS"
