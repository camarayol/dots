--- @diagnostic disable: undefined-global
local M = {}

M.yield_candidate = function(seg, text, quality)
    local c = Candidate('', seg.start, seg._end, text, '')
    c.quality = quality or 100
    yield(c)
end

return M
