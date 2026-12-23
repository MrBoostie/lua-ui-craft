package.path = "./?.lua;./?/init.lua;" .. package.path

local layout = require("ui.layout")
local interaction = require("ui.interaction")
local cache = require("ui.cache")

local failures, count = 0, 0
local function test(name, fn)
    count = count + 1
    local ok, err = pcall(fn)
    if not ok then
        failures = failures + 1
        print("FAIL " .. name .. ": " .. tostring(err))
    end
end

local function check(condition, message)
    if not condition then error(message or "assertion failed", 2) end
end

test("row_applies_gap_once", function()
    local row = layout.row({ 20, 30 }, 10, 4)
    check(row[1].x == 10 and row[1].width == 20)
    check(row[2].x == 34 and row[2].width == 30)
end)

test("rect_is_half_open", function()
    local rect = { x = 4, y = 8, width = 10, height = 12 }
    check(layout.contains(rect, 4, 8), "top-left edge is inside")
    check(not layout.contains(rect, 14, 8), "right edge is exclusive")
end)

test("value_is_clamped", function()
    check(layout.clamp(-2, 0, 10) == 0)
    check(layout.clamp(12, 0, 10) == 10)
end)

local function surface()
    return {
        x = 0, y = 0, width = 100, height = 40,
        controls = {
            { id = "go", x = 0, y = 0, width = 20, height = 20, action = "start" },
        },
    }
end

test("press_and_release_on_same_control_clicks", function()
    local s, p = surface(), interaction.new_pointer()
    check(interaction.press(p, s, 5, 5).consumed)
    local r = interaction.release(p, s, 6, 6)
    check(r.consumed and r.clicked and r.action == "start")
end)

test("press_on_blank_space_is_claimed", function()
    local s, p = surface(), interaction.new_pointer()
    check(interaction.press(p, s, 60, 30).consumed)
    local r = interaction.release(p, s, 60, 30)
    check(r.consumed and not r.clicked)
end)

test("press_outside_is_passed_through", function()
    local s, p = surface(), interaction.new_pointer()
    check(not interaction.press(p, s, 150, 5).consumed)
    check(not interaction.release(p, s, 5, 5).consumed, "release belongs to the original recipient")
end)

test("release_outside_control_does_not_click", function()
    local s, p = surface(), interaction.new_pointer()
    interaction.press(p, s, 5, 5)
    local r = interaction.release(p, s, 50, 5)
    check(r.consumed and not r.clicked)
end)

test("changed_action_between_press_and_release_does_not_click", function()
    local s, p = surface(), interaction.new_pointer()
    interaction.press(p, s, 5, 5)
    s.controls[1].action = "stop"
    check(not interaction.release(p, s, 5, 5).clicked)
end)

test("disabled_control_never_clicks", function()
    local s, p = surface(), interaction.new_pointer()
    s.controls[1].disabled = true
    interaction.press(p, s, 5, 5)
    check(not interaction.release(p, s, 5, 5).clicked)
end)

test("hidden_mid_press_still_consumes_release", function()
    local s, p = surface(), interaction.new_pointer()
    interaction.press(p, s, 5, 5)
    s.hidden = true
    interaction.cancel(p)
    local r = interaction.release(p, s, 5, 5)
    check(r.consumed and not r.clicked)
end)

test("unchanged_frame_makes_zero_host_writes", function()
    local writes = 0
    local c = cache.new(function() writes = writes + 1 end)
    cache.set(c, "status", "text", "Ready")
    cache.set(c, "status", "visible", true)
    check(writes == 2)
    cache.set(c, "status", "text", "Ready")
    cache.set(c, "status", "visible", true)
    check(writes == 2, "identical frame wrote to host")
    cache.forget(c, "status")
    cache.set(c, "status", "text", "Ready")
    check(writes == 3, "recreated resource must be written")
end)

test("buttons_are_captured_independently", function()
    local s, p = surface(), interaction.new_pointer()
    interaction.press(p, s, 5, 5, 1)
    interaction.press(p, s, 60, 30, 2)
    check(interaction.release(p, s, 60, 30, 2).consumed, "right release owned")
    local r = interaction.release(p, s, 5, 5, 1)
    check(r.consumed and r.clicked, "left capture survives a right press")
end)

test("release_of_button_pressed_elsewhere_is_not_consumed", function()
    local s, p = surface(), interaction.new_pointer()
    interaction.press(p, s, 5, 5, 1)
    check(not interaction.press(p, s, 150, 5, 2).consumed)
    check(not interaction.release(p, s, 5, 5, 2).consumed, "right release belongs elsewhere")
    check(interaction.release(p, s, 5, 5, 1).clicked)
end)

test("cancel_covers_every_held_button", function()
    local s, p = surface(), interaction.new_pointer()
    interaction.press(p, s, 5, 5, 1)
    interaction.press(p, s, 5, 5, 2)
    interaction.cancel(p)
    check(not interaction.release(p, s, 5, 5, 1).clicked)
    local r = interaction.release(p, s, 5, 5, 2)
    check(r.consumed and not r.clicked)
end)

test("nil_is_a_cacheable_value", function()
    local writes = {}
    local c = cache.new(function(_, _, v) writes[#writes + 1] = v == nil and "nil" or v end)
    cache.set(c, "status", "icon", nil)
    check(#writes == 1, "first nil reaches the host")
    cache.set(c, "status", "icon", nil)
    check(#writes == 1, "repeated nil is skipped")
    cache.set(c, "status", "icon", "warn")
    cache.set(c, "status", "icon", nil)
    check(#writes == 3 and writes[3] == "nil", "clearing to nil is written")
end)

if failures > 0 then
    error(failures .. " of " .. count .. " tests failed", 0)
end
print("lua-ui-craft example tests: " .. count .. " ok")
