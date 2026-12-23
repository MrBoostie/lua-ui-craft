# Lua UI engineering patterns

## Choose the model deliberately

- **Immediate mode:** describe the visible UI every frame; UI state lives in explicit data keyed by stable IDs. It is a strong fit for inspectors, debug tools, and highly dynamic screens. Watch for repeated text measurement and allocations.
- **Retained mode:** widgets persist and receive events; layout and rendering can be invalidated selectively. It is a strong fit for complex menus, focus-heavy controls, and persistent accessibility semantics. Watch for stale ownership and lifecycle leaks.
- **Hybrid:** retain model/focus/layout state while producing a small render command list per frame. This is often the best boundary for game/addon UIs because it keeps host calls replaceable.

## Recommended boundaries

```text
host events -> input adapter -> UI state/model -> layout -> interaction -> draw commands -> renderer adapter
```

The core should be able to run with a fake renderer. The renderer should not know whether a button came from a tree, a declarative description, or an immediate call sequence.

## Invalidation

Track the smallest useful invalidation scopes:

- **paint dirty:** colors, hover, animation, or visual state changed;
- **layout dirty:** size, text, font, constraints, or child membership changed;
- **tree dirty:** children were added, removed, or reordered;
- **data dirty:** application data changed and the view must reconcile.

Do not invalidate the entire UI because a pointer moved if only hover paint changed. Conversely, do not cache layout across a font, scale, or localization change.

## Interaction ordering

Resolve interaction in this order unless the host has a stronger convention:

1. modal capture and active drag;
2. topmost visible element under the pointer;
3. keyboard/gamepad focus target;
4. background navigation or dismissal.

Define whether pointer-down, pointer-up, or both are required for activation. Keep that rule consistent across controls.

## Large lists

For a list with many rows, compute the visible index range from scroll offset and viewport height, then bind/reuse row views. Preserve row state by domain ID, not visible index. Test a reorder while a row has focus and a scroll while a drag is active.

## Adapter contract

A minimal renderer often needs only `rect`, `text`, `line`, `clip_push`, and `clip_pop`; a minimal input snapshot needs pointer position/buttons, text input, key transitions, and wheel delta. Keep optional capabilities discoverable rather than branching through every widget.
