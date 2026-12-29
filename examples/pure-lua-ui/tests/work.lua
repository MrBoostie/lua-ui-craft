-- Compare the same visible rows, not elapsed time. The reference visits
-- every row and clips; the windowed path binds only intersecting rows.
local viewport = require("ui.viewport")
local cache = require("ui.cache")

local rows, pitch, frames = {}, 20, 120
for i = 1, 10000 do rows[i] = { id = i, label = "Item " .. i, action = "inspect" } end
local s = { x = 0, y = 0, width = 200, height = 400, controls = {} }
local scanned, bound, writes = 0, 0, 0
local c = cache.new(function() writes = writes + 1 end)

for frame = 1, frames do
    local scroll = (frame - 1) * 7
    viewport.bind(s, rows, pitch, scroll)
    local visible = 0
    for i, row in ipairs(rows) do
        scanned = scanned + 1
        local top = (i - 1) * pitch - scroll
        if top < s.height and top + pitch > 0 then
            visible = visible + 1
            local control = s.controls[visible]
            assert(control.id == row.id and control.y == top and control.label == row.label)
        end
    end
    assert(visible == #s.controls)
    bound = bound + #s.controls
    for slot, control in ipairs(s.controls) do cache.set(c, slot, "text", control.label) end
end

local before = writes
for slot, control in ipairs(s.controls) do cache.set(c, slot, "text", control.label) end
assert(writes == before)
print(string.format("%d frames: %d full-scan visits, %d windowed bindings, %d cached text writes, %d on replay",
    frames, scanned, bound, writes, writes - before))
