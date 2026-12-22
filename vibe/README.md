# Mistral Vibe support in this fork

Personal fork of [obra/superpowers](https://github.com/obra/superpowers) maintaining
Mistral Vibe support on the branch **`vibe-support`**, rebased onto upstream `dev`.

## Status

- Vibe loads this plugin through its **foreign Claude Code-format adaptation**
  (the `.claude-plugin/plugin.json` marker): all 15 skills in `skills/` load and are
  invocable (model via the `skill` tool, user via `/skill-name`).
- Vibe does **not** run hooks or executable code from adapted foreign plugins, so the
  upstream `SessionStart` bootstrap does not fire and skills would not auto-trigger.
- The bootstrap is therefore provided by a **user-level `session_start` hook**
  (`~/.vibe/hooks.toml`, block in [`vibe/hooks.toml`](hooks.toml)) that runs
  [`vibe/superpowers_bootstrap.py`](superpowers_bootstrap.py) inside this plugin and
  injects the `using-superpowers` skill as `hook_specific_output.additional_context` —
  the same mechanism the upstream `hooks/session-start` script uses for other harnesses.
- `hooks/session-start` on this branch additionally gained a `SUPERPOWERS_HARNESS=vibe`
  platform branch emitting Vibe's wire format directly (first in the platform chain, so
  it wins even when `CLAUDE_PLUGIN_ROOT` is also set), with a `vibe` output shape and
  test case in `tests/hooks/test-session-start.sh`. This is ready for whenever a
  hook-dispatch path into Vibe exists (see "Why not a native manifest" below).

## Why not a native manifest (root `plugin.json`)?

Upstream enforces an invariant in `tests/antigravity/test-plugin-manifest.sh`: the repo
root must not contain `plugin.json`, `hooks.json`, or `rules/` — "a root plugin.json
would be read instead of `.antigravity-plugin/plugin.json`". Vibe's native plugin format
requires a root `plugin.json` (with the `ai.mistral.vibe` extension) to load
`ai.mistral.vibe/hooks.toml`, so the native-manifest route (as proposed in upstream
PR [#2760](https://github.com/obra/superpowers/pull/2760)) conflicts with that invariant
on current `dev`. This fork keeps the invariant intact and uses the user-level hook
instead. If upstream ever agrees on a mechanism (marker directory, exception, or Vibe-side
support), the `SUPERPOWERS_HARNESS=vibe` branch in `hooks/session-start` is ready.

## Install

```sh
git clone https://github.com/osmalpkoras/superpowers ~/.vibe/plugins/superpowers
cd ~/.vibe/plugins/superpowers && git checkout vibe-support
```

Merge the block from [`vibe/hooks.toml`](hooks.toml) into `~/.vibe/hooks.toml`
(create the file if missing), then restart Vibe (`/clear` or restart) so the plugin and
the hook load. Verify: the `/` menu lists the superpowers skills, and in a clean session
sending `Let's make a react todo list` should auto-trigger `brainstorming` before any
code is written (the upstream acceptance test for new harnesses).

Project-scoped alternative: clone into `.vibe/plugins/superpowers` inside a project
(requires a trusted folder) and use a project `.vibe/hooks.toml` instead.

## Update workflow (rebase onto upstream)

Working clone (this repository, e.g. `~/dev/Career/superpowers`) has remotes
`origin` = this fork and `upstream` = obra/superpowers:

```sh
git fetch upstream
git rebase upstream/dev          # replay vibe-support onto the latest upstream dev
# resolve any conflicts, then re-run the tests:
bash tests/hooks/test-session-start.sh
bash tests/antigravity/test-plugin-manifest.sh
git push --force-with-lease origin vibe-support
```

Then update the installed plugin mirror (a pure mirror, no local changes):

```sh
cd ~/.vibe/plugins/superpowers
git fetch origin && git reset --hard origin/vibe-support
```

Rebase rewrites the branch history, hence `--force-with-lease`. If you prefer never
force-pushing, use `git merge upstream/dev` instead — same result, messier graph.
For a personal support branch, rebase + `--force-with-lease` is the cleaner habit.

## Tests

```sh
bash tests/hooks/test-session-start.sh        # full suite incl. the vibe output shape
bash tests/antigravity/test-plugin-manifest.sh # upstream layout invariant (must pass)
```

Model-eval tests under `tests/claude-code/` are not run here (they need model access).
