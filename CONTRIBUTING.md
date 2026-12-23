# Contributing

Thanks for helping make Lua UI work less haunted.

## Before opening a pull request

- Keep the skill framework-agnostic unless a host-specific detail is explicitly isolated as an adapter example.
- Prefer a small, testable rule over a broad slogan.
- Add or update a dependency-free example when changing behavior guidance.
- Run `python3 /home/openclaw/.openclaw/agents/main/agent/codex-home/skills/.system/skill-creator/scripts/quick_validate.py lua-ui-craft` from the repository root.
- Run `LUA_BIN=lua5.4 ./tests/run.sh` when a Lua interpreter is available.
- Add every external source that materially influenced the change to the README references.

## Pull requests

Explain the problem, the chosen UI model, and how the change affects state ownership or frame cost. Avoid adding a framework dependency just to demonstrate a pattern.

## Commits

Use short imperative subjects, for example `docs: clarify focus ownership` or `test: cover disabled controls`.
