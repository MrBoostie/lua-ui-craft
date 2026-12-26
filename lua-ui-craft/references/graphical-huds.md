# Graphical HUDs and planning panels

## Choose the visual from the question

| User question | Display | Decision rule |
| --- | --- | --- |
| How many more? | `4 / 6` with proportional fill | Reserve a full track for completion. On a 20-pixel track, 99 of 100 gets 19 pixels. |
| Did any one hit meet the goal? | `Single hit ≥ 15,000` with an unmet or met marker | Compare the best confirmed hit to the threshold. Two hits of 8,000 leave it unmet. |
| Am I in range? | Marker over a preferred band, distance and direction such as `Too far` | Compare the raw distance to the limits before rounding. Clamp only the marker to the scale. |
| What just changed? | Current HP over a fading damage trail | Update the number and solid fill immediately. Animate only the previous extent behind them. |

If the goal is unknown, show `4 / ?` and suppress the fill. If a timer expires, label the outcome explicitly so a partial bar cannot imply that work can continue.

Keep animation history in UI state. Use elapsed time from an injected clock. Snap to the current reading on a target, profile or range-status change, and after a long pause. A new target must never inherit the old one's damage trail. Offer a way to disable motion.

## Compose resizable artwork

- Keep the track, trail, fill, frame and label in that paint order. Give the whole gauge one layout rectangle. Decorative layers have no input targets.
- For a textured bar with two end caps, stretch the center. Limit each cap to half the available width rounded down. A five-pixel fill with four-pixel caps becomes `2 + 1 + 2`. Skip zero-width pieces and hide any previously visible retained handles.
- For an ornate panel, use nine-slice scaling. Keep corners intact where space permits, stretch edges along one axis and the center along both. Compute shared pixel edges once. Keep texture coordinates and resource handles in the renderer adapter.
- Resolve skin assets before drawing. Fall back to the base skin, then a plain shape or short label in the same bounds. Cache missing assets until reload or skin change. Retire old textures only after the renderer has finished using them.

## Make a dense icon strip inspectable

For a uniform strip, cache cell rectangles until the origin, scale, size, spacing or count changes. An adapter can batch the artwork while the core keeps each item's ID, accessible name and focus target. Preserve a distinct marker for the active item during hover.

One hover region can serve the whole strip. Reject points outside the strip first. With 16-pixel icons and a 4-pixel gap, local x positions 16 through 19 hit no item and 20 starts the second. Check against the same rectangles used for paint, especially after fractional scaling. Show detail on focus as well as hover. A missing icon should keep its slot and label.

## Let users place a HUD without waiting for an event

1. In setup, feed a clearly labelled sample snapshot through the normal layout. Include a full party, long names and rare states. Keep sample data out of live actions, alerts and saved observations.
2. Allow drag and wheel scaling on the chosen panel. Store a screen anchor and logical offset per axis. Given pixel widths, use `x = (viewportWidth - panelWidth) * anchor + offset * scale`. A right anchor of 1 and offset of −12 keep a 12-unit inset. Clamp after resizing.
3. On exit, restore fresh live data and clear preview animation history. For a click-through HUD, cancel active gestures, consume their matching releases and let new input through. Keep unlock and reset reachable by command even with no target.

## Turn a status grid into a plan

Keep comparable slots on the same axes across filters. For example, put equipment slots in rows and upgrade families in columns. Use a selection outline independent of each cell's status. Show the selected item's next step, destination, required quantities and storage locations alongside the grid.

Label the scope of totals, such as **Next step for all pieces** or **Full path for this piece**. Aggregate requirements by material ID before subtracting available stock once. If two upgrades each need three stones and the user owns four, each is individually possible but the combined list still needs two. List unchecked currencies separately. Recompute totals when inventory or scope changes, leaving hover and selection cheap.

## Check transitions

- **Offline** — switch targets mid-animation, lock and unlock between press and release, and remove one icon while its neighbor has focus. Check the first frame after each change for stale values, lost focus or accidental actions.
- **In the host** — inspect seams and label contrast at fractional scale. Switch skins with a panel open. Verify that wheel input zooms the world over a passive HUD and scales only the chosen panel during setup.
