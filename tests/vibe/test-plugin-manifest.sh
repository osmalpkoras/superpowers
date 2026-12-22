#!/usr/bin/env bash
# Manifest checks for this fork's native Mistral Vibe support: the root
# plugin.json (Agent Plugins 1.0 manifest with the ai.mistral.vibe extension)
# and ai.mistral.vibe/hooks.toml (session_start bootstrap dispatch).
# Note: Vibe's detect_plugin_source_format() requires the exact native
# $schema string to load a root plugin.json as native (foreign markers are
# then ignored), so the schema check below is load-bearing.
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

# Union manifest: the same root plugin.json must ALSO satisfy Antigravity's
# marketplace requirements (agy reads a root plugin.json instead of
# .antigravity-plugin/plugin.json), so neither reader breaks. Vibe strips
# these unknown top-level keys with non-fatal warnings (_validate_defined_fields).
claude_manifest = json.loads(
    (repo_root / ".claude-plugin" / "plugin.json").read_text(encoding="utf-8"))
assert_equal(manifest.get("displayName"), "Superpowers", "Antigravity displayName")
desc = manifest.get("description") or ""
if len(desc) > 160:
    raise AssertionError(f"description is {len(desc)} chars; Antigravity cards fit at most 160")
prompts = manifest.get("suggestedPrompts")
if not isinstance(prompts, list) or not 1 <= len(prompts) <= 3:
    raise AssertionError("suggestedPrompts must be a list of 1-3 prompts (Antigravity)")
if not manifest.get("category"):
    raise AssertionError("missing category (Antigravity)")
logo = manifest.get("logo")
if not logo or not (repo_root / logo).is_file():
    raise AssertionError(f"logo {logo!r} missing (Antigravity)")
assert_equal(manifest.get("version"), claude_manifest.get("version"),
             "version matches .claude-plugin (Antigravity)")
assert_equal(manifest.get("author"), claude_manifest.get("author"),
             "author matches .claude-plugin (Antigravity)")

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
