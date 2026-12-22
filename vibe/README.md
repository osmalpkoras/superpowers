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

## Fork deviation (deliberate)

Upstream bans a root `plugin.json` (`tests/antigravity/test-plugin-manifest.sh`:
"a root plugin.json would be read instead of .antigravity-plugin/plugin.json"). This
fork ships one on purpose for Vibe native loading; the antigravity test in this fork is
scoped accordingly (root `hooks.json` and `rules/` remain banned). **Use upstream
obra/superpowers for other harnesses** (Antigravity, Cursor, …). Upstream PR
[#2760](https://github.com/obra/superpowers/pull/2760) proposes the same root-manifest
route for Vibe; if it ever merges, this fork can go back to tracking upstream directly.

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
bash tests/antigravity/test-plugin-manifest.sh  # fork-scoped layout invariant
```

Model-eval tests under `tests/claude-code/` are not run here (they need model access).
