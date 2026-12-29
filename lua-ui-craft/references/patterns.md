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

A practical layering for a retained panel:

1. **Host** owns host events and injects the API, clock, snapshot reader, command dispatcher, settings, and feedback. It reuses the existing event loop and separates per-frame work from slower ticks.
2. **View decisions** turn a snapshot and time into labels, actions, and reasons. No drawing.
3. **Panel** owns presentation state: tab, page, focus, compact mode, temporary feedback. It creates controls once and refreshes values and visibility.
4. **Widgets** own resource names, textures, measured text, geometry, hit tests, capture, and deletion.

For a desktop-style or dense game panel, make the ownership visible in the code:

- The **root** owns the child tree, global modal stack, and top-level event dispatch. It stops propagation when a child consumes an event.
- The **panel** owns tabs, selected IDs, scroll offsets, compact mode, pending feedback, and other presentation state. It does not own the application's inventory, job, or account data.
- A **widget** owns logical resource IDs, local geometry, and the request to release what it acquired. The renderer adapter owns native handles and shared-resource lifetime; its release path unregisters callbacks before destroying handles, and a repeated release is safe.
- A **store/observer boundary** owns reconciliation. Observers receive a snapshot or event payload; they do not reach into renderer objects or mutate the model during paint.

This structure makes a UI portable between a custom renderer, a retained toolkit, and a declarative host without allowing host objects to become accidental state.

## Screen regions

A control panel usually stabilizes into four regions. Keep each in the same place across modes so the eye does not have to search.

| Region | Contents | Stable |
| --- | --- | --- |
| Title | Name, context, fold/hide | Drag space, control positions |
| Summary | Current activity, target, progress or warning | Visible even in compact view |
| Body | One task, a short list, or focused gauges | Aligned names, numbers, units, row actions |
| Action and feedback | A specific verb, stop/cancel while active, result or recovery hint | Stop reachable; success never hides an error |

Use progressive disclosure: summary first ("12 / 30 complete"), then comparable rows at fixed columns, then detail on selection. Going back restores filter, selection, and page.

## Invalidation

Track the smallest useful invalidation scopes:

- **paint dirty:** colors, hover, animation, or visual state changed;
- **layout dirty:** size, text, font, constraints, or child membership changed;
- **tree dirty:** children were added, removed, or reordered;
- **data dirty:** application data changed and the view must reconcile.

Do not invalidate the entire UI because a pointer moved if only hover paint changed; hovering a row should never rebuild the list or rescan data. Group host handles by region (frame, content, hover/scrollbar, popup) and refresh only affected groups. Do not cache layout across a font, scale, or localization change.

## Geometry and scale

- Lay out in logical units at scale 1. `screen = origin + logical * scale`.
- To size adjacent pieces, round **both edges** and subtract, rather than rounding width; otherwise seams and overlaps appear at fractional scales.
- Use one rectangle for both drawing and hit testing, and invert the same transform for input.
- Use half-open rectangles (`x <= px < x + w`) so adjacent controls never share a pixel.
- For a scrolling body: convert the pointer to logical units, reject points outside the viewport, then subtract the body origin and add the scroll offset.
- Without clipping support, page through a fixed pool of complete rows and hide unused rows as a group.
- Hosts that measure text asynchronously: mark changed text for measurement, let a frame pass, then align using measured extents. Bound retries on zero widths. A label's width does not clip its text; shorten, wrap, or page.
- Reserve space for pending content (images, remote data) and keep a text fallback for failed loads.

## Interaction ordering

Resolve interaction in this order unless the host has a stronger convention:

1. modal capture and active drag (the press owner gets the release);
2. topmost visible element under the pointer;
3. keyboard/gamepad focus target;
4. background navigation or dismissal.

Activation is press **and** release on the same unchanged control. Define it once and keep it consistent across controls.

### Radial and compound controls

For a wheel, segmented selector, icon rail, or other compound control:

1. Compute the visible segments from stable item IDs, the center, radius, gap, and angle range.
2. Store the resulting geometry in render data and use it for paint, pointer hit testing, hover labels, and focus order.
3. On an interactive surface, reject the center hole, outer dead zone, and angular gaps explicitly while still consuming the press and matching release. Never let an interactive gap fall through to the world or a background button. On a passive/click-through surface, let new presses pass through.
4. Give keyboard/controller users a deterministic order and a readable selected state. Pointer position alone is not an accessible focus model.
5. If the item set changes while pressed, consume the release but do not activate a different segment. A passive surface still consumes releases for presses it already owned.

The same rule applies to grids and icon strips: the rectangles or segments that are painted are the only actionable targets.

If a requested gap is at least one slot's angular span, mark that segment collapsed and non-actionable; never normalize a negative span into a wrapped segment. Clamp negative gaps to zero or reject them at the layout boundary.

### Dense panels and feedback

Use a stable shell for settings, dashboards, inspectors, and configuration-heavy tools:

```text
title/context -> summary/status -> body/controls -> action + feedback
```

Keep the summary visible in compact mode. Put the next useful action beside the state it changes. Treat toasts as transient reinforcement, not the source of truth: persistent results belong in the panel, command output, or an activity/history view. For save/load/delete flows, expose pending, success, refusal, and failure as distinct states and preserve a recoverable path after an error.

## Focus and reorder

Use actionable hit targets as focus targets, keyed by identity (domain ID + action). After sort, filter, or reflow, restore focus by identity and keep the first visible entry anchored. If the focused entry disappeared, choose a visible neighbor and cancel any pending press on it.

## Large lists

Compute the visible index range from scroll offset and viewport height, then bind/reuse row views. Preserve row state by domain ID, not visible index. Test a reorder while a row has focus and a scroll while a drag is active. See [Bound list work](field-guide.md#bound-list-work) for the formulas and anchor policy.

## Lifecycle

- **Identity change** (login, profile, character): wait for a valid identity, dispose the previous UI, validate saved values, load the right preferences.
- **Scene or data change**: clear invalid selections, pending confirmations, and cached rows; rebuild from fresh observations. Confirmations for disruptive actions expire and are tied to the same target.
- **Failure**: guard entry points, report once, stop the repeating error, clean up partial resources, offer a reset; fall back to a simpler display if one exists.
- **Unload**: release focus, cancel pending UI work, delete each resource exactly once, clear references, unregister events.

## Rewriting an existing UI

1. Record current commands, settings keys, visibility defaults, status meanings, feedback, shortcuts, and per-profile behavior. Capture a representative session in tests before touching rendering.
2. Map each displayed field to its authoritative source and each control to its existing handler. Extract shared decisions where the old UI mixes formatting and logic. Preserve text feedback for users who hide the UI.
3. Implement one complete task first, including refusal, stop, and recovery. Keep the old UI available during migration, but only one renderer visible and handling input at a time.
4. Migrate preferences with defaults for missing fields; keep explicit `false` distinct from missing. Preserve unrelated settings. Test an old settings file, a clean install, and a reset. Document behavior changes and recovery.

## Verification matrix

| Offline check | Pass condition |
| --- | --- |
| Fake clock and data snapshots | Waiting, empty, ready, active, stale, refused, and failed states show the right instruction and action. A refused command never shows success. |
| Real event sequences | One dispatch per valid click. None for release outside, mid-press reorder or mode change, hide, disabled, or a double-click onto a replacement. An unchanged refresh between press and release still allows the click. |
| Fake renderer | Tracks live resources, writes, and delayed measurement. Fails on duplicate creation, writes after deletion, and leaks after repeated open/fold/reset/unload. |
| Extremes | Corners, shared edges, long labels, empty pages, maximum rows, resolution changes, restored off-screen positions, min/max scale. |
| Injected render error | One useful diagnostic, no recurring errors, commands still work, reset recovers. |

In the real host, check font spacing, draw order, contrast against light and dark backgrounds, input alignment, and whether clicks or wheel leak into the world, at small, normal, and large scales.

## Adapter contract

A minimal renderer often needs only `rect`, `text`, `line`, `clip_push`, and `clip_pop` (or create/update/delete for retained hosts); a minimal input snapshot needs pointer position/buttons, text input, key transitions, and wheel delta, plus a way to report whether each event was consumed. Keep optional capabilities discoverable rather than branching through every widget. [Cache successful retained writes](field-guide.md#missing-or-repeated-writes) to avoid redundant setters. Comparing values, computing layout and submitting immediate draws still cost time.
