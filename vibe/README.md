# Mistral Vibe support in this fork

Personal fork of [obra/superpowers](https://github.com/obra/superpowers), **Vibe-native**
on branch `vibe-support` (the fork's default branch), rebased onto upstream `dev`.

## Out of the box

- Root `plugin.json`: Agent Plugins 1.0 manifest with the `ai.mistral.vibe` extension.
  Vibe's `detect_plugin_source_format()` (`vibe/core/plugins/_compatibility.py` in
  mistralai/mistral-vibe) loads a native-schema root `plugin.json` as a **native**
  plugin immediately — foreign markers (`.claude-plugin` etc.) are then ignored for Vibe.
- `ai.mistral.vibe/hooks.toml`: `session_start` hook dispatching through
  `hooks/run-hook.cmd` with `SUPERPOWERS_HARNESS=vibe` (plugin hooks run in the plugin
  directory with `PLUGIN_ROOT` set).
- `hooks/session-start`: `SUPERPOWERS_HARNESS=vibe` platform branch, first in the chain,
  emitting Vibe's wire format (`hook_specific_output.additional_context`), with a `vibe`
  output shape + test case in `tests/hooks/test-session-start.sh`.
- Result: `git clone https://github.com/osmalpkoras/superpowers ~/.vibe/plugins/superpowers`
  + restart Vibe = all 15 skills load **and** the `using-superpowers` bootstrap is
  injected at session start. No manual edits, no user-level hook files.

## Union manifest — nothing breaks for other tools

The root `plugin.json` serves **two readers at once**:

- **Vibe** loads it natively (exact Agent Plugins 1.0 `$schema` + `ai.mistral.vibe`
  extension; `detect_plugin_source_format()` prefers it over all foreign markers).
  Vibe strips the Antigravity-only top-level fields (`displayName`, `logo`,
  `suggestedPrompts`, `category`) before validation and reports them as
  **non-fatal warnings** ("Ignored unknown manifest field …") — expected, harmless.
- **Antigravity** reads a root `plugin.json` instead of `.antigravity-plugin/plugin.json`
  (upstream's own layout comment), and finds a complete marketplace manifest:
  `displayName`, `logo` (assets/antigravity-logo.png, 512×512 PNG), `suggestedPrompts`,
  `category`, description ≤ 160 chars, version/author matching `.claude-plugin`.
  `tests/antigravity/test-plugin-manifest.sh` in this fork validates the manifest agy
  would actually read (root when present), so this stays guarded.

All other harnesses keep reading their own marker directories
(`.claude-plugin/`, `.codex-plugin/`, `.kimi-plugin/`, `.cursor-plugin/`, …), which are
untouched; no root `hooks.json` or `rules/` is shipped (both remain banned — a root
`hooks.json` would run on every model call, Cursor loads any `rules/*.md`).

Residual risk, honestly stated: `agy plugin validate` could not be run here (agy not
installed) — if you have Antigravity, run it against the clone once. Upstream PR
[#2760](https://github.com/obra/superpowers/pull/2760) proposes a Vibe root manifest
without the Antigravity union fields, which is why it conflicts with upstream's
layout invariant; this fork's union approach avoids that conflict.

## Update workflow (rebase onto upstream)

Working clone (e.g. `~/dev/Career/superpowers`) has remotes `origin` = this fork and
`upstream` = obra/superpowers:

```sh
git fetch upstream
git rebase upstream/dev          # replay vibe-support onto the latest upstream dev
# resolve any conflicts, then re-run the tests:
bash tests/vibe/test-plugin-manifest.sh
bash tests/hooks/test-session-start.sh
bash tests/antigravity/test-plugin-manifest.sh
git push --force-with-lease origin vibe-support
```

Then update the installed plugin mirror (a pure mirror, no local changes):

```sh
cd ~/.vibe/plugins/superpowers
git fetch origin && git reset --hard origin/vibe-support
```

Rebase rewrites branch history, hence `--force-with-lease`. If you prefer never
force-pushing, use `git merge upstream/dev` instead — same result, messier graph.
For a personal support branch, rebase + `--force-with-lease` is the cleaner habit.
Pushes to the fork authenticate via `git -c credential.helper='!gh auth git-credential'`
(no global git config changes).

## Tests

```sh
bash tests/vibe/test-plugin-manifest.sh         # native manifest + hooks.toml checks
bash tests/hooks/test-session-start.sh          # full suite incl. the vibe output shape
bash tests/antigravity/test-plugin-manifest.sh  # union manifest validated for Antigravity + layout invariant
```

Model-eval tests under `tests/claude-code/` are not run here (they need model access).
