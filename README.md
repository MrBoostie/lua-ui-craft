# Lua UI Craft

<p align="center">
  <img src="assets/lua-ui-craft.svg" alt="Lua UI Craft" width="180">
</p>

<p align="center"><strong>Framework-agnostic UI engineering for Lua and Luau.</strong><br>
Cleaner state. Deterministic layout. Explicit input. Fewer cursed frame loops.</p>

<p align="center">
  <a href="https://github.com/MrBoostie/lua-ui-craft/actions/workflows/test.yml"><img src="https://github.com/MrBoostie/lua-ui-craft/actions/workflows/test.yml/badge.svg" alt="Tests"></a>
  <a href="https://github.com/MrBoostie/lua-ui-craft/releases"><img src="https://img.shields.io/github/v/release/MrBoostie/lua-ui-craft?display_name=tag" alt="Latest release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/MrBoostie/lua-ui-craft" alt="MIT License"></a>
  <a href="https://github.com/MrBoostie/lua-ui-craft/stargazers"><img src="https://img.shields.io/github/stars/MrBoostie/lua-ui-craft?style=flat" alt="GitHub stars"></a>
</p>

Lua UI Craft is an agent skill for designing, implementing, reviewing, and testing Lua/Luau user interfaces. It works for game HUDs, addon panels, tool windows, menus, overlays, and custom widget systems without assuming Love2D, ImGui, Roblox, FFXI, or any other host.

> The goal is not another widget library. The goal is to help an agent make UI code that survives contact with the second screen, the third input method, and the inevitable 400-row list.

## What it teaches

- choosing immediate, retained, or hybrid UI intentionally;
- separating model state, UI state, layout, interaction, and rendering;
- stable widget identity when rows reorder;
- press/release input ownership that prevents click-through and stale actions;
- truthful request-vs-confirmation feedback and explicit loading/error states;
- thin host adapters and testable pure geometry;
- invalidation scopes that do not repaint the universe on mouse movement;
- focus, modal capture, clipping, scrolling, and disabled-state contracts;
- practical performance checks for allocations, measurement, batching, host writes, and list virtualization.

## Install / use

Copy the [`lua-ui-craft/`](lua-ui-craft/) directory into the skill directory used by your agent, or invoke it directly as `$lua-ui-craft` when installed by your skill manager.

Example prompt:

```text
Use $lua-ui-craft to refactor this Lua HUD so input routing is explicit, rows keep focus when sorted, and layout can be tested without the game client.
```

## Runnable contract example

[`examples/pure-lua-ui/`](examples/pure-lua-ui/) is deliberately tiny and host-independent. It demonstrates deterministic row layout, half-open hit testing, clamping, press/release pointer capture (including disabled controls, changed actions, and hide-mid-press), and a write cache that makes unchanged frames free.

```sh
LUA_BIN=lua5.4 ./tests/run.sh
```

The example is a contract specimen, not a new UI framework. The CI matrix runs it on Lua 5.1 and 5.4.

## The frame boundary

```mermaid
flowchart LR
  A[Host events] --> B[Input adapter]
  B --> C[UI state + model]
  C --> D[Deterministic layout]
  D --> E[Interaction resolution]
  E --> F[Draw commands]
  F --> G[Renderer adapter]
  G --> H[Host graphics API]
```

Host-specific calls belong at the edges. The core should be able to run with a fake renderer and a synthetic input snapshot.

## References and projects learned from

These are worth studying for different reasons. The skill does not copy their code.

- [Lua 5.4 Reference Manual](https://www.lua.org/manual/5.4/manual.html) — language semantics and standard-library contracts.
- [SUIT](https://github.com/vrld/SUIT) — a compact immediate-mode UI with straightforward layout ideas.
- [Slab](https://github.com/flamendless/Slab) — a pure-Lua immediate-mode toolkit for LÖVE with runnable examples and debug tooling.
- [LuaJIT-ImGui](https://github.com/sonoro1234/LuaJIT-ImGui) — a practical FFI binding approach, backend separation, and examples around Dear ImGui.
- [Dear ImGui bindings list](https://github.com/ocornut/imgui/wiki/Bindings) — a useful map of Lua and LuaJIT binding options.
- [FFXI Chronicle](https://github.com/jintawk/ffxi-chronicle) — region-grouped window handles, hit rectangles registered during layout, identity-based focus restore, and placeholder space for delayed content.
- A Windower addon UI guide (Lua 5.1 retained panels; private, not published, so no link) — press/release ownership, request-vs-confirmation feedback, write caching, lifecycle and error boundaries, and fake-renderer leak tests.
- [awesome-love2d](https://github.com/love2d-community/awesome-love2d) — a broad catalog for finding host libraries without pretending one UI model fits every project.

When extending this skill, add every new source that materially changes its guidance here. Keep links close to the claim they support.

## Project map

```text
lua-ui-craft/
├── lua-ui-craft/             # installable agent skill
│   ├── SKILL.md              # workflow and guardrails
│   ├── agents/openai.yaml    # UI metadata
│   └── references/patterns.md
├── examples/pure-lua-ui/     # framework-free Lua contract example
├── tests/run.sh              # tiny test entrypoint
└── .github/workflows/test.yml
```

## Contributing

Good contributions make the skill more precise, portable, and testable. See [CONTRIBUTING.md](CONTRIBUTING.md). If a new project or document materially influenced the guidance, link it in this README.

## License

MIT. See [LICENSE](LICENSE).
