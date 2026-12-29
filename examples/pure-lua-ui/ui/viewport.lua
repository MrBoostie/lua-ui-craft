-- Uniform rows in logical pixels, with clipping. Build the ID index only
-- when membership/order changes. Never key focus or commands by pool slot.
local layout = require("ui.layout")
local M = {}

function M.index(rows)
    local positions = {}
    for i, row in ipairs(rows) do
        assert(row.id ~= nil and not positions[row.id], "expected unique row IDs")
        positions[row.id] = i
    end
    return positions
end

-- Inclusive one-based bounds. An empty window returns first > last.
function M.range(count, pitch, height, scroll)
    assert(pitch > 0 and height >= 0, "invalid viewport dimensions")
    local offset = layout.clamp(scroll, 0, math.max(0, count * pitch - height))
    if count == 0 or height == 0 then return 1, 0, offset end
    return math.floor(offset / pitch) + 1, math.min(count, math.ceil((offset + height) / pitch)), offset
end

-- Reuse the controls array as both a paint list and the interaction surface.
-- The renderer clips to the surface and hides slots beyond the new length.
function M.bind(surface, rows, pitch, scroll)
    local first, last, offset = M.range(#rows, pitch, surface.height, scroll)
    local controls = surface.controls
    local used = 0
    for i = first, last do
        used = used + 1
        local row, c = rows[i], controls[used] or {}
        c.x, c.y = surface.x, surface.y + (i - 1) * pitch - offset
        -- Use the next row's top so fractional pitches share the same edge.
        local bottom = surface.y + i * pitch - offset
        c.width, c.height = surface.width, bottom - c.y
        c.hidden = row.hidden
        c.id, c.action, c.disabled, c.label = row.id, row.action, row.disabled, row.label
        controls[used] = c
    end
    for i = #controls, used + 1, -1 do controls[i] = nil end
    return offset
end

-- Save the old first control's ID and inset (surface.y - control.y) before
-- reordering. If filtered out, keep the old offset. bind clamps either way.
function M.restore(positions, pitch, id, inset, fallback)
    local i = positions[id]
    if not i then return fallback end
    return (i - 1) * pitch + inset
end

return M
