-- Unicode 输入（U + 十六进制）
local KEYWORD = 'U'
local MAX_CODE = 0x10FFFF

return function(input, seg)
    if not seg:has_tag('unicode') then return end

    local hex = input:match('^' .. KEYWORD .. '(%x%x+)$')
    if not hex then return end

    local code = tonumber(hex, 16)
    if code > MAX_CODE then
        yield(Candidate('unicode', seg.start, seg._end, '数值超限！', ''))
        return
    end

    yield(Candidate('unicode', seg.start, seg._end, utf8.char(code), string.format('U%x', code)))
    if code < 0x10000 then
        for i = 0, 15 do
            yield(Candidate('unicode', seg.start, seg._end, utf8.char(code * 16 + i),
                string.format('U%x~%x', code, i)))
        end
    end
end
