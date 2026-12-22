#!/usr/bin/env bash
# Manifest checks for this fork's native Mistral Vibe support: the root
# plugin.json (Agent Plugins 1.0 manifest with the ai.mistral.vibe extension)
# and ai.mistral.vibe/hooks.toml (session_start bootstrap dispatch).
# Note: Vibe's detect_plugin_source_format() requires the exact native
# $schema string to load a root plugin.json as native (foreign markers are
# then ignored), so the schema check below is load-bearing. The root manifest
# is Vibe-only on purpose: per the official Antigravity docs,
# .antigravity-plugin/plugin.json takes precedence over root plugin.json in
# multi-provider repositories, so agy never reads it (that marker manifest is
# validated by tests/antigravity/test-plugin-manifest.sh).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MANIFEST="$REPO_ROOT/plugin.json"
HOOKS="$REPO_ROOT/ai.mistral.vibe/hooks.toml"

python3 - "$MANIFEST" "$REPO_ROOT" <<'PY'
import json
import sys
from pathlib import Path

manifest_path, repo_root = Path(sys.argv[1]), Path(sys.argv[2])
manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
pkg = json.loads((repo_root / "package.json").read_text(encoding="utf-8"))

def assert_equal(actual, expected, label):
    if actual != expected:
        raise AssertionError(f"{label}: expected {expected!r}, got {actual!r}")

assert_equal(manifest.get("name"), "superpowers", "plugin name")
assert_equal(manifest.get("version"), pkg.get("version"), "version matches package.json")
assert_equal(
    manifest.get("$schema"),
    "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json",
    "schema (exact string required for Vibe native detection)",
)

ext = manifest.get("extensions", {}).get("ai.mistral.vibe")
if not isinstance(ext, dict):
    raise AssertionError("missing extensions['ai.mistral.vibe']")
assert_equal(ext.get("schemaVersion"), 1, "ai.mistral.vibe schemaVersion")
for key in ("displayName", "toolNamespace"):
    if not ext.get(key):
        raise AssertionError(f"ai.mistral.vibe missing {key!r}")

# The root manifest is Vibe-only on purpose: per the official Antigravity
# docs, .antigravity-plugin/plugin.json takes precedence over root plugin.json
# in multi-provider repositories, so agy never reads it (that file is validated
# by tests/antigravity/test-plugin-manifest.sh). This fork registers the root
# manifest in .version-bump.json so version bumps stay in sync.
version_config = json.loads((repo_root / ".version-bump.json").read_text(encoding="utf-8"))
if not any(entry.get("path") == "plugin.json" and entry.get("field") == "version"
           for entry in version_config.get("files", [])):
    raise AssertionError(".version-bump.json does not register plugin.json")

if not (repo_root / "skills" / "using-superpowers" / "SKILL.md").is_file():
    raise AssertionError("skills/using-superpowers/SKILL.md missing")

print("vibe manifest OK")
PY

for needle in 'type = "session_start"' 'SUPERPOWERS_HARNESS=vibe' 'run-hook.cmd' 'session-start' '$PLUGIN_ROOT'; do
    if ! grep -q -- "$needle" "$HOOKS"; then
        echo "ai.mistral.vibe/hooks.toml missing: $needle" >&2
        exit 1
    fi
done
echo "vibe hooks.toml OK"
