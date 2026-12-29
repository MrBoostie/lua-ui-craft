-- Run from any directory with Lua 5.1 or 5.4. No host, network or clock.
-- One replaceable read per panel. To test your implementation, adapt the
-- functions above the traces; keep the sequence and assertions unchanged.
local function new_panel()
    return { status = "waiting" }
end

local function request(panel)
    -- A fresh table is an opaque identity, not a counter reset on reopen.
    local token = {}
    panel.pending, panel.status = token, "pending"
    return token
end

local function finish(panel, token, outcome, value)
    if token == nil or panel.pending ~= token then return false end
    panel.pending = nil
    panel.status = outcome
    if outcome == "ready" then panel.value = value end
    return true
end

local function reset(panel)
    panel.pending, panel.value, panel.status = nil, nil, "waiting"
end

-- A slow refresh cannot overwrite a newer result. Zero is real data.
local p = new_panel()
assert(p.status == "waiting" and p.value == nil)
local slow = request(p)
local fast = request(p)
assert(p.status == "pending" and p.value == nil)
assert(finish(p, fast, "ready", 0))
assert(not finish(p, slow, "ready", 99))
assert(not finish(p, fast, "failed"))
assert(p.status == "ready" and p.value == 0)

-- A refused refresh keeps the last observation, not a fabricated success.
local refused = request(p)
assert(finish(p, refused, "refused"))
assert(p.status == "refused" and p.value == 0)

-- Fire a synthetic deadline. A late failure must not clear the retry.
local expired = request(p)
assert(finish(p, expired, "stale"))
assert(p.status == "stale" and p.value == 0)
local retry = request(p)
assert(not finish(p, expired, "failed"))
assert(p.status == "pending" and finish(p, retry, "ready", 8))
assert(p.value == 8)

-- Reuse the same panel for a different profile, even with the same row IDs.
local previous = request(p)
reset(p)
reset(p)
assert(p.status == "waiting" and p.value == nil)
local current = request(p)
assert(not finish(p, previous, "ready", 42))
assert(p.value == nil and finish(p, current, "ready", 3))
assert(p.status == "ready" and p.value == 3)
print("lua-ui-craft: refresh, refusal, timeout/retry and profile reset traces passed")
