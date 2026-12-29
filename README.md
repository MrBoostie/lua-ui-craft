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
- [graphical HUDs and planning panels](lua-ui-craft/references/graphical-huds.md) with resizable artwork, accurate gauges, sample data for setup and actionable status grids;
- practical performance checks for allocations, measurement, batching, host writes, and list virtualization.

## Install / use

Copy the [`lua-ui-craft/`](lua-ui-craft/) directory into the skill directory used by your agent, or invoke it directly as `$lua-ui-craft` when installed by your skill manager.

Example prompt:

```text
Use $lua-ui-craft to refactor this Lua HUD so input routing is explicit, rows keep focus when sorted, and layout can be tested without the game client.
```

## Debug by symptom

Start with the [field guide](lua-ui-craft/references/field-guide.md) if a recycled row fires the wrong command, a late response replaces newer data, or a failed renderer write never recovers. The installed skill includes a [standalone replay](lua-ui-craft/scripts/replay.lua) for out-of-order refreshes, timeouts and profile switches. From inside the copied skill directory:

```sh
lua scripts/replay.lua
```

The replay uses synthetic completions. Substitute your panel's functions to test the same sequences without a client or sleeps.

## Runnable contract example

[`examples/pure-lua-ui/`](examples/pure-lua-ui/) is deliberately tiny and host-independent. It demonstrates deterministic layout, half-open hit testing, clamping, pointer capture across visibility and click-through changes, and a write cache for unchanged frames. [`gauge.lua`](examples/pure-lua-ui/ui/gauge.lua) turns counts and single-hit thresholds into display states and pixel widths, then splits a bar into caps and a center.

```sh
LUA_BIN=lua5.4 ./tests/run.sh
```

Run the above from the repository root. The CI matrix runs the contracts, list comparison and standalone replay on Lua 5.1 and 5.4. No widget library or host required.

The [viewport example](examples/pure-lua-ui/ui/viewport.lua) keeps capture on the domain ID while reusing visible controls. The [work comparison](examples/pure-lua-ui/tests/work.lua) checks visible IDs, labels and positions against a full scan over 120 scroll frames. For 10,000 rows, 20-pixel pitch and a 400-pixel viewport, it compares 1,200,000 reference visits with 2,514 windowed bindings. Replaying the final text properties makes zero additional writes. These are operation counts for a synthetic workload, not timings or an end-to-end speedup.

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
- [LUIS](https://github.com/SiENcE/luis) — grid and flex layout, layered dispatch, themes, focus handling, and a radial dialogue wheel in LÖVE.
- [lite](https://github.com/rxi/lite) — a polished Lua application with retained views, event propagation, keyboard focus, styling, and plugin boundaries.
- [Enoria](https://github.com/alexmercier25/Enoria) — declarative Luau composition with a store/observer boundary, render pass, and scroll/page widgets.
- [Basalt](https://github.com/tintedslug/Basalt) — a dense single-file Luau panel with tabs, themes, config persistence, toasts, and explicit teardown; useful as both a visual reference and a lifecycle review target.
- [FFXI Chronicle](https://github.com/jintawk/ffxi-chronicle) — region-grouped window handles, hit rectangles registered during layout, identity-based focus restore, and placeholder space for delayed content.
- A Windower addon UI guide (Lua 5.1 retained panels; private, not published, so no link) — press/release ownership, request-vs-confirmation feedback, write caching, lifecycle and error boundaries, and fake-renderer leak tests.
- [awesome-love2d](https://github.com/love2d-community/awesome-love2d) — a broad catalog for finding host libraries without pretending one UI model fits every project.

### FFXI Lua interfaces

These examples came from the [FFXI addon landscape](https://github.com/MrBoostie/ffxi-addon-landscape) and GitHub searches. The links point to the implementations behind the [HUD guide](lua-ui-craft/references/graphical-huds.md).

| Addon | What to study |
| --- | --- |
| [Mistglass](https://github.com/redhairss/mistglass/blob/25c9606438b6d1c2220276948512089609cc4089/docs/hud.png) | Compare the HUD preview with the [nine-slice panel and skin fallback](https://github.com/redhairss/mistglass/blob/25c9606438b6d1c2220276948512089609cc4089/addon/mistglass/mist/lib.lua#L21-L65) and [screen anchors](https://github.com/redhairss/mistglass/blob/25c9606438b6d1c2220276948512089609cc4089/addon/mistglass/mist/layout.lua#L76-L92). |
| [EnemyHUD](https://github.com/Grimdarts/EnemyHUD/blob/b146c5fde5ba2be6ad6fbfab88e115dc99eb3003/EnemyHUD.lua#L82-L101) | Rounded caps shrink as a bar empties. A [separate damage trail](https://github.com/Grimdarts/EnemyHUD/blob/b146c5fde5ba2be6ad6fbfab88e115dc99eb3003/EnemyHUD.lua#L531-L550) shows recent loss behind current HP. |
| [Omen](https://github.com/linktri3363/Omen/blob/acf88b51e8d1d5e09962eb215020d6c8f87dbb7a/Omen.lua#L232-L324) | The same objective rows handle sample and live data, with proportional counts and binary single-hit goals. |
| [VanaRange](https://github.com/Hexxys/VanaRange/blob/601b99046272c973dc33283d2c73c06b2ce8f72c/vrprofiles.lua#L54-L75) | Range decisions stay immediate while the marker smooths within a state. The [HUD](https://github.com/Hexxys/VanaRange/blob/601b99046272c973dc33283d2c73c06b2ce8f72c/vrhud.lua#L77-L154) labels demo readings and supports a click-through lock. |
| [Codex World Time](https://github.com/Kalrir/Codex/blob/f308a3295afb56aa5df65504324f4ac0ddefface/WorldTime.lua#L584-L675) | An eight-icon day strip caches geometry, rejects gaps on hover and [falls back to short names](https://github.com/Kalrir/Codex/blob/f308a3295afb56aa5df65504324f4ac0ddefface/WorldTime.lua#L882-L948) for missing icons. |
| [Forge](https://github.com/linktri3363/Forge/blob/00f671401a431ea82bfaad8df03453ab34a96c37/ui.lua#L309-L365) | The equipment grid keeps selection distinct from readiness. Its [shopping list](https://github.com/linktri3363/Forge/blob/00f671401a431ea82bfaad8df03453ab34a96c37/planner.lua#L115-L141) totals shared materials before checking stock. |

When extending this skill, add every new source that materially changes its guidance here. Keep links close to the claim they support.

The non-FFXI sources above reinforce four portable rules: make retained ownership explicit, use painted geometry as the only hit geometry, keep dense-panel feedback durable rather than toast-only, and treat host resources/observers as owned lifecycles. They are references for patterns, not dependencies or code to copy.

## Project map

```text
lua-ui-craft/
├── lua-ui-craft/             # installable agent skill
│   ├── SKILL.md              # workflow and guardrails
│   ├── agents/openai.yaml    # UI metadata
│   ├── scripts/replay.lua    # standalone asynchronous read traces
│   └── references/
│       ├── field-guide.md
│       ├── patterns.md
│       └── graphical-huds.md
├── examples/pure-lua-ui/     # framework-free Lua contract example
├── tests/run.sh              # tiny test entrypoint
└── .github/workflows/test.yml
```

## Contributing

Good contributions make the skill more precise, portable, and testable. See [CONTRIBUTING.md](CONTRIBUTING.md). If a new project or document materially influenced the guidance, link it in this README.

## License

MIT. See [LICENSE](LICENSE).
