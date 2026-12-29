---
name: lua-ui-craft
description: Build, review, rewrite, or debug Lua/Luau user interfaces with clean state boundaries, deterministic layout, safe input ownership, adapter-friendly rendering, and measurable performance. Use for game UIs, addon panels, overlays, HUDs, tool windows, menus, and custom widget systems regardless of engine or framework, including bugs like click-through, stale buttons, flicker, leaks, or per-frame cost.
---

# Lua UI Craft

Use this skill when a Lua UI needs to become easier to reason about, safer to extend, or cheaper to run. Keep the UI framework-agnostic until the host's actual constraints are known; the host adapter should be the only place that knows about Love2D, a game addon API, ImGui, a retained widget toolkit, or a bespoke renderer.

## Start with the failure

For a bug or review, capture the smallest event sequence that distinguishes the broken behavior from the intended one. Replay it before and after the change. For a new UI, start with one complete task including failure and recovery. Pick the relevant reference, not every file:

| Symptom or task | First check |
| --- | --- |
| Wrong row fires, popup leaks clicks, scrolling stalls | [Replay the press and bound the list work](references/field-guide.md#wrong-row-or-click-through) |
| Stale result after retry, zoning or reopening | [Replay out-of-order replies](references/field-guide.md#late-replies) |
| Missing paint after an error, host calls every frame | [Trace one property](references/field-guide.md#missing-or-repeated-writes) |
| Architecture, scaling, focus, migration | [Engineering patterns](references/patterns.md) |
| Artwork, layered gauges, preview mode, planning grids | [Graphical HUDs](references/graphical-huds.md) |

## Workflow

1. **Read before designing.** Read the target project's entry point, command handler, settings, existing UI, and tests. Prefer the project's existing renderer and widget code over introducing a new one. If several copies of a widget library exist, compare them before porting a control.
2. **Identify the host contract.** Record Lua/Luau version, frame and tick callbacks, coordinate space and scale, input events (including whether the UI can consume them), text measurement (synchronous or delayed), clipping support, resource create/delete rules, and whether rendering is immediate or retained. Do not invent APIs from a familiar engine.
3. **Design with real content.** Sketch the busiest view and the smallest useful view using actual long names, counts, and error messages. Decide what the user must see at a glance: what is happening, what they can do next, and why an action is unavailable.
4. **Choose the UI model.** Retained mode for persistent trees and focus-heavy screens; immediate mode for tools and highly dynamic screens; a hybrid when a persistent model feeds an immediate renderer. State the choice in the implementation notes.
5. **Choose the screen shell.** For a retained or hybrid panel, assign ownership before adding widgets: the root owns the tree and global dispatch, the panel owns presentation state, and each widget owns its geometry, focus target, logical resource IDs, and teardown requests. The renderer adapter owns native handles and destruction. For a declarative UI, keep the store and reconciliation boundary explicit; do not let a widget silently become application state.
6. **Split the flow into phases** — collect input, update model, compute layout, resolve hit/focus routing, then render. Rendering must not mutate application state or perform I/O. Keep both directions testable:
   ```text
   host data -> snapshot -> view decisions -> panel -> widgets -> renderer adapter
   typed command or UI action -> shared handler -> validation -> app state
   ```
7. **Give interactive elements stable identity.** Derive IDs from domain identity (item ID + action), never array position. Keep focus, hover, pressed, and open/closed state outside paint code.
8. **Own input explicitly.** Follow the press/release rules below. Most serious UI bugs in game hosts are input-ownership bugs.
9. **Keep adapters thin and writes minimal.** Pass a small renderer/input interface into the core. Convert host events once at the boundary. Cache the last value sent to the host and skip identical writes.
10. **Budget work.** Avoid per-frame table/string/closure creation in hot paths, repeated text measurement, unbounded tree walks, and duplicate draw calls. Measure before optimizing, then document the chosen budget.
11. **Test behavior without a window, then say what remains.** See Testing. Report which checks were offline and which still need the real host.

## Input ownership

- An interactive surface **claims presses even on blank space** to prevent accidental world clicks. Skip explicitly passive, click-through overlays when routing new presses and wheel events. When switching to passive mode, cancel pending actions and keep ownership of any releases still owed.
- An owned press creates two obligations: **consume the matching release** even after teardown, and **fire only for the same action**. Arm only an enabled target. Capture `{id, action}` by value, then hit-test the current topmost target inside the current clip at release. Looking up the original ID is not a hit test.
- A release whose press happened elsewhere belongs to the original recipient. Pair each mouse button independently.
- With overlapping windows, route new presses to the topmost eligible window and releases to the press owner.
- When a control can change meaning (Start becomes Stop), make sure a double-click cannot invoke the replacement.
- **Disabled means no handler**, not just a grey color. Clear or guard the callback, and recheck eligibility in the shared handler even if the last snapshot said ready.
- Test controls before drag regions. During drag or resize, preserve the initial grab offset.
- Text or controller focus is taken explicitly and released on cancel, hide, scene/zone change, and teardown.
- For radial or segmented controls, generate segment geometry once from the same model used to paint it. Use that geometry for hit testing, hover, and keyboard/controller focus; do not approximate a wedge with a rectangular target.
- When a compound control has an alternate input path (keyboard, controller, search, or command), keep it available when the pointer is hidden or the control is click-through.

## Truthful state

- A click **requests** an action; only the next authoritative observation confirms it. Never show success for a command that may have been refused.
- Unknown must never look like zero. Distinguish *waiting for data*, *empty after a successful read*, *stale*, *refused*, and *failed*.
- A transient success message never covers an unresolved error. Stop/cancel stays reachable while something is running.
- Pair color with a word, marker, or number. Distinguish temporary hover/press from persistent selection. Reserve warning colors for conditions that need attention.
- Keep the app usable through commands or another path when the UI is hidden or broken.
- Dense panels should expose a stable summary, the next actionable control, and a feedback region. Do not make a toast the only record of a save, load, reset, or destructive action.
- Persistence controls are a request flow: validate input, report pending work if it is asynchronous, distinguish created/overwritten/loaded/failed, and require explicit confirmation before deletion or overwrite when data loss is possible.

## Implementation rules

- Prefer small pure functions for geometry, constraints, navigation, and view decisions (snapshot + time -> labels, actions, reasons).
- Return explicit results such as `{ consumed = true, clicked = false }`; do not hide control flow in callbacks or globals.
- Separate **model state** (the user's data), **UI state** (focus, page, scroll, compact mode), and **render data** (rectangles, colors, draw commands). Do not save game/app state into UI preferences.
- Give every logical resource exactly one owner. A widget owns its logical resource IDs and requests release during teardown; the renderer adapter owns native handles, shared-resource reference counts, host writes, and actual destruction. Create once, update values and visibility, release exactly once, and clear references. Avoid duplicate event registration on reopen.
- Rebind a callback only when its action key changes, not on every refresh.
- Separate user visibility preference from temporary suppression (loading, cutscene, zoning). Hidden UIs do no expensive reads and intercept no new input.
- Wrap UI entry points in an error boundary (`pcall`/`xpcall`): report once, stop the repeating failure, clean up partial resources, keep core logic working, and offer a tested reset.
- Clamp window position against the current resolution on load, move, resize, and resolution change; provide a reset-position command. Save on drag completion, not every frame.
- Validate text and external data before it reaches widgets. Clamp scroll offsets and numeric input at the boundary.
- Stop event propagation deliberately. A child that handles a click should return `consumed = true`; a parent should not invoke its fallback action merely because a descendant exists.
- On teardown, cancel gestures and pending callbacks before deleting host objects. Unregister observers once, clear references, and make a second teardown a harmless no-op.

## Lua pitfalls in UI code

- `value or default` turns a saved `false` into the default. Use `if value == nil then value = default end` for booleans and keep "explicitly off" distinct from "missing".
- `cond and a or b` returns `b` when `a` is `false`/`nil`.
- `#t` is undefined for tables with holes; track counts explicitly for sparse row pools.
- `string.sub` truncates bytes, not characters; shortening a label can split a multibyte (UTF-8 or host-encoded) character. Truncate on character boundaries.
- Closures and string concatenation inside per-frame draw code allocate; hoist them or cache formatted strings by value.
- Lua 5.1 lacks `goto`, and both 5.1 and default LuaJIT lack integer division `//`, the `utf8` library, and `table.unpack` (use `unpack`). Write for the declared version.
- Avoid mutable module-level singleton state unless the host requires it; it survives reloads in some hosts and leaks between instances in others.

## Performance checklist

Before calling a UI “fast,” inspect:

- redundant property writes on an unchanged retained frame (target: zero); immediate hosts still need draw submission;
- allocations and temporary strings per frame;
- layout invalidation frequency and repeated text measurement;
- number and ordering of draw calls, state changes, and clip changes;
- hit-test scope (topmost-first, viewport-bounded);
- list virtualization or a fixed row pool for large collections;
- refresh cadence chosen by how fast the user needs each piece of information, with pointer feedback kept immediate and expensive reads (inventory scans, file I/O) on slower intervals;
- texture/font lifetime and cache eviction;
- cost when hidden, minimized, or off-screen.

Do not cargo-cult immediate or retained mode. The right question is whether the state and invalidation model matches the screen's change rate and host API.

## Testing

The installed skill includes [a standalone replay](scripts/replay.lua) for asynchronous reads. Run `lua scripts/replay.lua` from the skill directory or adapt the traces to the project's test runner. The full repository also has `examples/pure-lua-ui/` and `tests/run.sh`; do not assume those exist in a skill-only install. Keep the same shape in a real project:

```lua
local p, s = interaction.new_pointer(), surface()
interaction.press(p, s, 5, 5)
s.controls[1].action = "stop"           -- meaning changed mid-press
assert(not interaction.release(p, s, 5, 5).clicked)
```

Name tests after observable rules: `disabled_control_never_clicks`, `hidden_mid_press_still_consumes_release`, `reordered_rows_keep_focus`, `unchanged_frame_makes_zero_host_writes`. If the host cannot run in CI, fake only the adapter and keep the core real. A good fake renderer tracks live resources and fails on duplicate creation, writes after deletion, and leaks after repeated open/close/reset/unload. Drive real event sequences, not handler calls.

Offline tests cannot prove real font spacing, draw order, contrast, input alignment, or camera behavior. When done, report the tests run, the in-host checks still pending, and how to reopen or reset the UI.

For review findings, cite the location, trigger, observed outcome and smallest regression test. Separate reproduced failures from risks. For performance claims, name the workload, baseline, counter and what was not measured. Record external sources that informed the work in the project's README.
