# Contributing

Thanks for helping make Lua UI work less haunted.

## Before opening a pull request

- Keep the skill framework-agnostic unless a host-specific detail is explicitly isolated as an adapter example.
- Prefer a small, testable rule over a broad slogan.
- Add or update a dependency-free example when changing behavior guidance.
- From the repository root, run `python3 "$SKILL_CREATOR/scripts/quick_validate.py" lua-ui-craft` with `SKILL_CREATOR` pointing to your local [skill-creator](https://github.com/openai/skills/tree/main/skills/.system/skill-creator) directory. Its validator needs PyYAML.
- Run `LUA_BIN=lua5.1 ./tests/run.sh` and `LUA_BIN=lua5.4 ./tests/run.sh` with the interpreters available to you. If editing the installed replay, also run it with only the `lua-ui-craft/` directory present.
- Add every external source that materially influenced the change to the README references.

## Pull requests

Explain the problem, the chosen UI model, and how the change affects state ownership or frame cost. Avoid adding a framework dependency just to demonstrate a pattern.

## Commits

Use short imperative subjects, for example `docs: clarify focus ownership` or `test: cover disabled controls`.
