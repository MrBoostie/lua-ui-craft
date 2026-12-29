-- Write cache in front of a host renderer: forwards a property only when it
-- changes, so an unchanged settled frame costs zero host calls. `nil` is a
-- valid value (e.g. clearing a property); it is stored as a sentinel so a
-- cached nil differs from a property never written.
local M = {}

local NIL = {}

function M.new(sink)
    return { sink = sink, last = {} }
end

function M.set(cache, id, prop, value)
    local props = cache.last[id]
    if not props then
        props = {}
        cache.last[id] = props
    end
    local stored = value
    if stored == nil then stored = NIL end
    if props[prop] == stored then return false end
    -- The adapter raises on failure. A partial write makes even the old
    -- value uncertain; leave it unknown until a write returns successfully.
    props[prop] = nil
    cache.sink(id, prop, value)
    props[prop] = stored
    return true
end

-- Call when the host resource is destroyed so a recreated one is written fully.
function M.forget(cache, id)
    cache.last[id] = nil
end

return M
