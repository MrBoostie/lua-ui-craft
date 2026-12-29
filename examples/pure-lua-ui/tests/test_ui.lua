package.path = "./?.lua;./?/init.lua;" .. package.path

local layout = require("ui.layout")
local interaction = require("ui.interaction")
local cache = require("ui.cache")
local gauge = require("ui.gauge")
local radial = require("ui.radial")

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

test("counts_round_to_pixels_but_reserve_the_last_one_for_completion", function()
    local state, width = gauge.objective("count", 4, 6, 20)
    check(state == "progress" and width == 13)
    state, width = gauge.objective("count", 99, 100, 20)
    check(state == "progress" and width == 19)
    state, width = gauge.objective("count", 101, 100, 20)
    check(state == "met" and width == 20)
end)

test("single_hit_threshold_has_no_partial_fill", function()
    local state, width = gauge.objective("threshold", 14999, 15000, 20)
    check(state == "unmet" and width == 0)
    state, width = gauge.objective("threshold", 15000, 15000, 20)
    check(state == "met" and width == 20)
end)

test("unknown_goal_is_distinct_from_zero_progress", function()
    local state, width = gauge.objective("count", 4, nil, 20)
    check(state == "unknown" and width == nil)
    state, width = gauge.objective("count", 0, 6, 20)
    check(state == "progress" and width == 0)
end)

test("bar_caps_fit_even_a_one_pixel_fill", function()
    for width = 0, 20 do
        local left, middle, right = gauge.slices(width, 4)
        check(left == right and left >= 0 and left <= 4 and left % 1 == 0)
        check(middle >= 0 and left + middle + right == width)
        check(left == 4 or middle <= 1, "caps shrank before the center ran out")
    end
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

test("passive_hud_leaves_both_events_to_the_host", function()
    local s, p = surface(), interaction.new_pointer()
    s.pass_through = true
    check(not interaction.press(p, s, 5, 5).consumed)
    s.pass_through = false
    check(not interaction.release(p, s, 5, 5).consumed)
end)

test("release_over_passive_hud_still_belongs_to_the_press_owner", function()
    local s, p = surface(), interaction.new_pointer()
    check(interaction.press(p, s, 5, 5).consumed)
    s.pass_through = true
    local r = interaction.release(p, s, 5, 5)
    check(r.consumed and not r.clicked)
end)

test("locking_hud_mid_press_cancels_even_if_unlocked_before_release", function()
    local s, p = surface(), interaction.new_pointer()
    interaction.press(p, s, 5, 5)
    s.pass_through = true
    interaction.cancel(p)
    check(not interaction.press(p, s, 60, 30, 2).consumed)
    s.pass_through = false
    local r = interaction.release(p, s, 5, 5)
    check(r.consumed and not r.clicked)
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

test("enabling_a_held_button_does_not_arm_it", function()
    local s, p = surface(), interaction.new_pointer()
    s.controls[1].disabled = true
    check(interaction.press(p, s, 5, 5).consumed)
    s.controls[1].disabled = false
    local r = interaction.release(p, s, 5, 5)
    check(r.consumed and not r.clicked and r.action == nil)
end)

test("a_new_topmost_control_blocks_release_even_when_disabled", function()
    local s, p = surface(), interaction.new_pointer()
    interaction.press(p, s, 5, 5)
    table.insert(s.controls, 1, { id = "cover", x = 0, y = 0, width = 10, height = 10, disabled = true })
    local r = interaction.release(p, s, 5, 5)
    check(r.consumed and not r.clicked)
    check(not interaction.release(p, s, 5, 5).consumed)
end)

test("a_clipped_part_of_a_row_cannot_activate", function()
    local s, p = surface(), interaction.new_pointer()
    s.height = 10
    interaction.press(p, s, 5, 5)
    local r = interaction.release(p, s, 5, 10)
    check(r.consumed and not r.clicked)
end)

test("rebuilding_the_same_visible_action_preserves_a_click", function()
    local s, p = surface(), interaction.new_pointer()
    interaction.press(p, s, 5, 5)
    s.controls = surface().controls
    check(interaction.release(p, s, 5, 5).clicked)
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

local function radial_surface(items)
    return {
        x = 50, y = 50, outer_radius = 30,
        segments = radial.layout(items, 50, 50, 10, 30, -math.pi / 2, math.pi / 12),
    }
end

test("interactive_radial_gap_is_consumed_without_selecting", function()
    local wheel, pointer = radial_surface({
        { id = "a", action = "alpha" },
        { id = "b", action = "beta" },
    }), radial.new_pointer()
    local gap = radial.press(pointer, wheel, 50, 21)
    check(gap.consumed and gap.target == nil, "interactive wheel must own its gap")
    local release = radial.release(pointer, wheel, 50, 21)
    check(release.consumed and not release.clicked, "gap must not activate a segment")
end)

test("passive_radial_leaves_new_press_to_host", function()
    local wheel, pointer = radial_surface({
        { id = "a", action = "alpha" },
        { id = "b", action = "beta" },
    }), radial.new_pointer()
    wheel.pass_through = true
    check(not radial.press(pointer, wheel, 71, 50).consumed)
    check(not radial.release(pointer, wheel, 71, 50).consumed)
end)

test("passive_radial_still_consumes_release_it_already_owns", function()
    local wheel, pointer = radial_surface({
        { id = "a", action = "alpha" },
        { id = "b", action = "beta" },
    }), radial.new_pointer()
    check(radial.press(pointer, wheel, 71, 50).consumed)
    wheel.pass_through = true
    local release = radial.release(pointer, wheel, 71, 50)
    check(release.consumed and not release.clicked)
end)

test("replaced_radial_segment_consumes_release_without_clicking", function()
    local wheel, pointer = radial_surface({
        { id = "a", action = "alpha" },
        { id = "b", action = "beta" },
    }), radial.new_pointer()
    check(radial.press(pointer, wheel, 71, 50).target == "a")
    wheel.segments = radial.layout({
        { id = "b", action = "beta" },
        { id = "c", action = "gamma" },
    }, 50, 50, 10, 30, -math.pi / 2, math.pi / 12)
    local release = radial.release(pointer, wheel, 71, 50)
    check(release.consumed and not release.clicked and release.action == nil)
end)

test("single_item_radial_can_be_selected_across_a_full_turn", function()
    local wheel, pointer = {
        x = 50, y = 50, outer_radius = 30,
        segments = radial.layout({
            { id = "only", action = "solo" },
        }, 50, 50, 10, 30),
    }, radial.new_pointer()
    check(radial.press(pointer, wheel, 71, 50).target == "only")
    local release = radial.release(pointer, wheel, 71, 50)
    check(release.consumed and release.clicked and release.action == "solo")
end)

test("radial_lock_unlock_cancels_owned_action", function()
    local wheel, pointer = radial_surface({
        { id = "a", action = "alpha" },
        { id = "b", action = "beta" },
    }), radial.new_pointer()
    check(radial.press(pointer, wheel, 71, 50).target == "a")
    wheel.pass_through = true
    radial.cancel(pointer)
    wheel.pass_through = false
    local release = radial.release(pointer, wheel, 71, 50)
    check(release.consumed and not release.clicked and release.action == nil)
end)

test("oversized_radial_gap_disables_collapsed_segments", function()
    local segments = radial.layout({
        { id = "a", action = "alpha" },
        { id = "b", action = "beta" },
    }, 50, 50, 10, 30, -math.pi / 2, math.pi)
    check(segments[1].disabled and segments[2].disabled)
    check(radial.hit(segments, 71, 50) == nil)
    check(radial.hit(segments, 50, 71) == nil)
end)

test("cancelled_radial_release_survives_teardown", function()
    local wheel, pointer = radial_surface({
        { id = "a", action = "alpha" },
        { id = "b", action = "beta" },
    }), radial.new_pointer()
    check(radial.press(pointer, wheel, 71, 50).target == "a")
    radial.cancel(pointer)
    wheel.hidden = true
    wheel.segments = nil
    local release = radial.release(pointer, wheel, 71, 50)
    check(release.consumed and not release.clicked and release.action == nil)
    check(not radial.release(pointer, wheel, 71, 50).consumed, "capture must be cleared")
end)

test("disabled_radial_items_are_not_actionable", function()
    local items = { { id = "a", action = "alpha", disabled = true } }
    local wheel, p = radial_surface(items), radial.new_pointer()
    local press = radial.press(p, wheel, 71, 50)
    check(press.consumed and press.target == nil)
    items[1].disabled = false
    wheel.segments = radial_surface(items).segments
    local r = radial.release(p, wheel, 71, 50)
    check(r.consumed and not r.clicked)
    radial.press(p, wheel, 71, 50)
    items[1].disabled = true
    wheel.segments = radial_surface(items).segments
    check(not radial.release(p, wheel, 71, 50).clicked)
end)

test("collapsed_segments_do_not_export_inverted_paint_angles", function()
    local segment = radial.layout({ { id = "only" } }, 0, 0, 10, 30, 0, 7)[1]
    check(segment.disabled and segment.start_angle == nil and segment.end_angle == nil)
end)

test("a_failed_host_write_is_retried_then_cached", function()
    local calls = 0
    local c = cache.new(function()
        calls = calls + 1
        if calls == 2 then error("renderer unavailable") end
    end)
    check(cache.set(c, "status", "visible", true))
    check(not pcall(cache.set, c, "status", "visible", false))
    check(cache.set(c, "status", "visible", false))
    check(not cache.set(c, "status", "visible", false) and calls == 3)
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

require("tests.viewport")(test, check)

if failures > 0 then
    error(failures .. " of " .. count .. " tests failed", 0)
end
print("lua-ui-craft example tests: " .. count .. " ok")
