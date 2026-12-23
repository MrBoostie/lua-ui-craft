---
name: lua-ui-craft
description: Build, review, or refactor Lua/Luau user interfaces with clean state boundaries, deterministic layout, explicit input routing, adapter-friendly rendering, and measurable performance. Use for game UIs, tools, overlays, addons, HUDs, menus, and custom widget systems regardless of engine or framework.
---

# Lua UI Craft

Use this skill when a Lua UI needs to become easier to reason about, safer to extend, or cheaper to run. Keep the UI framework-agnostic until the host's actual constraints are known; the host adapter should be the only place that knows about Love2D, a game addon API, ImGui, a retained widget toolkit, or a bespoke renderer.

## Workflow

1. **Identify the host contract.** Record Lua/Luau version, frame callbacks, coordinate space, input callbacks, text/font API, clipping support, and whether rendering is immediate or retained. Do not invent APIs from a familiar engine.
2. **Choose the UI model.** Use retained mode for persistent trees and accessibility/focus; immediate mode for tools and highly dynamic screens; use a hybrid when a persistent model feeds an immediate renderer. State the choice in the implementation notes.
3. **Split the frame into phases:** collect input, update model, compute layout, resolve hit/focus/keyboard routing, then render. Rendering must not mutate application state or perform I/O.
4. **Give interactive elements stable identity.** Prefer explicit IDs derived from domain identity. Never use array position as identity when rows can reorder. Keep focus, hover, pressed, and open/closed state outside paint code.
5. **Make layout deterministic.** Use one coordinate convention, explicit constraints, and a single rounding policy. Layout should be testable without a graphics context. Cache only when invalidation is clear.
6. **Keep adapters thin.** Pass a small renderer/input interface into the core. Convert host events once at the boundary; do not scatter host-specific calls across widgets.
7. **Budget work.** Avoid per-frame table/string creation in hot paths, repeated font measurement, unbounded tree walks, and accidental duplicate draw calls. Measure before optimizing, then document the chosen budget.
8. **Test behavior without a window.** Cover layout, hit testing, keyboard/gamepad navigation, focus transitions, disabled controls, clipping/scroll boundaries, and stable identity. Add one integration smoke test against the host adapter when possible.

## Implementation rules

- Prefer small pure functions for geometry, constraints, navigation, and event decisions.
- Return explicit results such as `{ clicked = true, changed = false }`; do not hide control flow in callbacks or globals.
- Treat input as events or a per-frame snapshot. Consume an event at most once and define z-order precedence.
- Separate **model state** (the user's data), **UI state** (focus, expansion, scroll), and **render data** (rectangles, colors, draw commands).
- Give every widget a clear ownership rule for state and cleanup. A widget may not silently create a second source of truth.
- Make disabled, loading, error, and empty states first-class visual states.
- Clamp scroll offsets and numeric input at the boundary; validate text and external data before it reaches widgets.
- Prefer a command list or renderer interface when it makes testing and batching possible.
- Use local variables and module returns. Avoid mutable module-level singleton state unless the host explicitly requires it.
- When compatibility matters, write for the declared Lua version instead of relying on Lua 5.4 conveniences.

## Performance checklist

Before calling a UI “fast,” inspect:

- allocations and temporary strings per frame;
- layout invalidation frequency and repeated text measurement;
- number and ordering of draw calls, state changes, and clip changes;
- input hit-test scope (topmost-first, spatially indexed, or bounded by viewport);
- list virtualization/pooling for large collections;
- texture/font lifetime and cache eviction;
- behavior when the UI is hidden, minimized, or off-screen.

Do not cargo-cult immediate mode or retained mode. The right question is whether the chosen state and invalidation model matches the screen's change rate and host API.

## Testing pattern

Start with the dependency-free example in `examples/pure-lua-ui/`. Run its test file with the target Lua interpreter. For a real project, keep the same shape:

```lua
local layout = require("ui.layout")
local result = layout.row({ 20, 30 }, 100, 4)
assert(result[1].x == 0 and result[2].x == 24)
```

Test contracts, not implementation details. A useful test name describes an observable rule: `disabled_button_never_clicks`, `reordered_rows_keep_focus`, or `scroll_offset_is_clamped`. If the host cannot be run in CI, mock only the adapter and keep the core tests real.

## Reference routing

Read [patterns.md](references/patterns.md) when choosing a UI model, designing invalidation, or reviewing performance. Inspect the runnable example when you need a concrete pure-Lua contract. The repository README records the external projects and documentation used while shaping this skill; link any additional source you learn from in the README of the project being built.
