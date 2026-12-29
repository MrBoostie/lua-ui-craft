# Reproduce a UI failure before changing the architecture

## Wrong row or click-through

Trace one pointer and button. Record surface, current clip, first visible hit, action key, ownership, and dispatched command. A consumed event and a fired command are two different outcomes.

| Press | Between events | Release | Expected |
| --- | --- | --- | --- |
| Enabled A | Rebuild A with fresh tables | Same A and action | Consume and fire once |
| Disabled A | Enable A | Same A | Consume only |
| Enabled A | Rebind its slot to B | B, same action | Consume only |
| Enabled A | Cover A with a disabled control | Over both | Consume only |
| Enabled A | Shrink clip, leave A's rectangle alone | Outside clip, inside A | Consume only |
| Enabled A | Hide, cancel, destroy geometry | Anywhere | Consume once without touching geometry |
| Outside | Move UI under pointer | A | Pass through |

Route releases to the original surface, not whichever one is now on top. Cancel activation when a modal takes over or a target becomes ineligible, even if it returns before release. Keep the release obligation in the dispatcher until paired. Snapshot scalar keys, not a reference to a mutable row. Disabled controls block clicks behind them; explicitly passive overlays do not.

## Bound list work

For a dense, fixed-pitch list with clipping, let `n` be row count, `p > 0` row pitch, `h` viewport height and `s` scroll, all distances in the same logical units. Reject invalid dimensions. For `h == 0` or `n == 0`, bind nothing.

```lua
s = math.max(0, math.min(s, n * p - h))
local first = math.floor(s / p) + 1
local last = math.min(n, math.ceil((s + h) / p))
-- For i = first ... last, top = viewportY + (i - 1) * p - s.
```

At pitch 20 and height 40, scroll 0 shows rows 1–2; scroll 1 shows 1–3; scroll 20 shows 2–3. Clip partial rows for **both** paint and input. If pitch includes spacing, exclude the gap from the hit rectangle. Without clipping, page complete rows. For variable heights, keep cumulative edges, search for the first bottom strictly past `s`, then stop at the first top at or past `s + h`. Rebuild affected edges when text wraps or scale changes.

Keep three identities separate:

- **Domain ID + action** owns selection, focus and capture. Recheck eligibility after sorting or filtering, before dispatch.
- **First visible ID + inset** anchors the scroll. Save them before rebinding. On reorder, restore `(newIndex - 1) * p + inset`, then clamp. If the anchor disappeared, clamp the old offset. Don't steal focus just because the user scrolled.
- **Pool slot** owns the renderer handle. Overwrite every row-specific field and hide surplus handles when the list shrinks. Never store a pending click on the slot.

Build an ID-to-index map when order or membership changes, not on hover. Count rows read, rows bound, host writes and draw calls separately. Compare the same scroll trace against a slow full scan and assert the visible IDs, order and positions match. Count cold setup separately. A smaller loop is not a measured frame-time improvement.

## Late replies

Run `lua scripts/replay.lua` from the installed skill folder. Replace the small panel functions with the project's real read path; keep completion order under test control. A **replaceable read** has one current token per independent request stream. A new request supersedes its predecessor. Accept a completion only for the current token and retire it before notifying observers. A stale callback must not even clear the current spinner.

Use an opaque token captured by the local callback. Across serialization, correlate a returned request ID with a session generation instead. On profile change invalidate pending work, clear the old profile's data, and unsubscribe. On timeout, label cached values as last known and expose retry. Test a late success, a late failure and duplicate delivery without sleeps.

**Do not apply latest-wins to writes.** A timed-out purchase might have completed. Block blind retries, reconcile against authoritative state, and use host-supported idempotency keys when available. If the host cannot correlate replies, serialize requests or refresh from the source of truth rather than guessing by arrival order.

## Missing or repeated writes

Trace one retained property through `unknown → set A → repeat A → set B fails → retry B → destroy → recreate → set B`. Expect four setter attempts, including the failure. If a setter can mutate before failing, invalidate the old cached value before the call. Cache only after success; translate host failure returns into explicit adapter errors. Keep `false`, explicit `nil` and never-written distinct. Forget the resource on destruction even when the next instance reuses its logical ID.

Use immutable values or compare components, not a table mutated in place. A write cache does not remove the need to redraw an immediate-mode frame. In the host, check actual clipping, scale, draw order and focus escape; a fake setter cannot prove any of them.
