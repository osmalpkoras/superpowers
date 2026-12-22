#!/usr/bin/env python3
"""Superpowers bootstrap for Mistral Vibe (user-level session_start hook).

Vibe adapts foreign plugins (like this repository) for skills + MCP only and
does not run their SessionStart hooks, so the plugin's automatic bootstrap is
missing. This script replicates it natively: it reads the using-superpowers
SKILL.md from the installed plugin and prints Vibe's hook wire format
(hook_specific_output.additional_context) on stdout.

Wire this into ~/.vibe/hooks.toml as a session_start hook (see vibe/hooks.toml
in this directory for the ready-made block). The command should point at this
file inside the installed plugin (~/.vibe/plugins/superpowers), so fork
updates flow through automatically.

Fail-open: if the skill file is missing, exit 0 with no stdout.
Set SUPERPOWERS_PLUGIN_ROOT to override plugin discovery (used by tests).
"""
import json
import os
import sys


def plugin_root():
    env = os.environ.get("SUPERPOWERS_PLUGIN_ROOT")
    if env:
        return env
    # This script ships inside the plugin at <root>/vibe/, so prefer its own
    # location; fall back to the standard Vibe plugin directories.
    here = os.path.dirname(os.path.abspath(__file__))
    candidates = [
        os.path.dirname(here),  # <plugin root> (this file is <root>/vibe/)
        os.path.join(os.environ.get("VIBE_HOME") or os.path.expanduser("~/.vibe"),
                     "plugins", "superpowers"),
        os.path.join(os.getcwd(), ".vibe", "plugins", "superpowers"),
    ]
    for c in candidates:
        if os.path.isfile(os.path.join(c, "skills", "using-superpowers", "SKILL.md")):
            return c
    return candidates[0]


def main():
    root = plugin_root()
    skill = os.path.join(root, "skills", "using-superpowers", "SKILL.md")
    try:
        with open(skill, encoding="utf-8") as f:
            content = f.read().strip()
    except OSError as e:
        sys.stderr.write("superpowers-bootstrap: skill not found (%s); skipping\n" % e)
        return 0
    context = (
        "<EXTREMELY_IMPORTANT>\nYou have superpowers.\n\n"
        "**Below is the full content of your 'superpowers:using-superpowers' skill - "
        "your introduction to using skills. For all other skills, use the 'skill' tool:**\n\n"
        + content
        + "\n</EXTREMELY_IMPORTANT>"
    )
    json.dump(
        {
            "hook_specific_output": {"additional_context": context},
            "system_message": "superpowers bootstrap injected (using-superpowers skill)",
        },
        sys.stdout,
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
