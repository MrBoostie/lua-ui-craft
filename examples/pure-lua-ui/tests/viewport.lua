local viewport = require("ui.viewport")
local interaction = require("ui.interaction")
local cache = require("ui.cache")

local function panel()
    return { x = 10, y = 20, width = 80, height = 20, controls = {} }
end

local function rows(n)
    local result = {}
    for i = 1, n do result[i] = { id = i, action = "equip", label = "Gear " .. i } end
    return result
end

return function(test, check)
    test("range_matches_brute_force_intersection", function()
        for count = 0, 8 do
            for _, pitch in ipairs({ 1, 2.5, 10 }) do
                for _, height in ipairs({ 0, 1, 5, 10, 10.5, 100 }) do
                    for scroll = -1, count * pitch + 1, 0.5 do
                        local first, last, offset = viewport.range(count, pitch, height, scroll)
                        check(offset == math.max(0, math.min(scroll, count * pitch - height)))
                        check(first >= 1 and last <= count)
                        for i = 1, count do
                            local overlap = math.min(i * pitch, offset + height) - math.max((i - 1) * pitch, offset)
                            check((overlap > 0) == (first <= i and i <= last), "wrong visible row " .. i)
                        end
                    end
                end
            end
        end
    end)

    test("zero_row_pitch_and_duplicate_ids_fail_at_the_boundary", function()
        check(not pcall(viewport.range, 10, 0, 20, 0))
        check(not pcall(viewport.index, { { id = 1 }, { id = 1 } }))
    end)

    test("fractional_pitch_shared_edge_belongs_to_the_next_row", function()
        local s = { x = 0, y = 0, width = 80, height = 100, controls = {} }
        local p = interaction.new_pointer()
        viewport.bind(s, rows(11), 12.8, 33)
        local press = interaction.press(p, s, 1, 31)
        local release = interaction.release(p, s, 1, 31)
        check(press.target == 6 and release.clicked)
    end)

    test("recycled_slot_takes_visibility_from_the_current_row", function()
        local s, data, p = panel(), rows(2), interaction.new_pointer()
        data[1].hidden = true
        viewport.bind(s, data, 20, 0)
        local slot = s.controls[1]
        local press = interaction.press(p, s, 12, 21)
        local release = interaction.release(p, s, 12, 21)
        check(press.consumed and press.target == nil)
        check(release.consumed and not release.clicked)

        viewport.bind(s, data, 20, 20)
        check(s.controls[1] == slot and slot.id == 2 and slot.hidden == nil)
        press = interaction.press(p, s, 12, 21)
        release = interaction.release(p, s, 12, 21)
        check(press.consumed and press.target == 2)
        check(release.consumed and release.clicked)
    end)

    test("scroll_recycles_the_slot_not_the_press", function()
        local s, data, p = panel(), rows(10), interaction.new_pointer()
        viewport.bind(s, data, 10, 0)
        local slot = s.controls[1]
        check(interaction.press(p, s, 12, 21).target == 1)
        viewport.bind(s, data, 10, 10)
        check(slot == s.controls[1] and slot.id == 2)
        local r = interaction.release(p, s, 12, 21)
        check(r.consumed and not r.clicked)
    end)

    test("reorder_preserves_partial_anchor_and_focused_identity", function()
        local s, data = panel(), rows(10)
        local offset = viewport.bind(s, data, 10, 12.5)
        local id, inset = s.controls[1].id, s.y - s.controls[1].y
        local focus = s.controls[2].id
        table.insert(data, 1, { id = 99, action = "equip" })
        local positions = viewport.index(data)
        check(positions[focus] == 4 and data[positions[focus]].id == focus)
        viewport.bind(s, data, 10, viewport.restore(positions, 10, id, inset, offset))
        check(s.controls[1].id == id and s.controls[1].y == 17.5)
        check(s.controls[2].id == focus)
    end)

    test("filter_clamps_scroll_and_removes_stale_targets", function()
        local s = panel()
        local offset = viewport.bind(s, rows(100), 10, 505)
        check(#s.controls == 3)
        local data = rows(1)
        local fallback = viewport.restore(viewport.index(data), 10, s.controls[1].id, 5, offset)
        check(fallback == offset and viewport.bind(s, data, 10, fallback) == 0)
        check(#s.controls == 1 and s.controls[1].id == 1)
        viewport.bind(s, {}, 10, 0)
        check(#s.controls == 0)
    end)

    test("settled_viewport_writes_nothing_and_one_label_change_writes_once", function()
        local s, data, writes = panel(), rows(10000), 0
        local c = cache.new(function() writes = writes + 1 end)
        local function frame()
            viewport.bind(s, data, 10, 50005)
            for i, control in ipairs(s.controls) do cache.set(c, i, "text", control.label) end
        end
        frame()
        check(writes == 3 and s.controls[1].id == 5001)
        frame()
        check(writes == 3)
        data[5002].label = "Changed"
        frame()
        check(writes == 4)
    end)
end
