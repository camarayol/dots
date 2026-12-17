-- 长词优先（提升「西安」「提案」「图案」「饥饿」等词汇的优先级）
-- 不提升包含英文、数字的候选项
local COUNT = 2  -- 提升多少个词语
local IDX = 4    -- 插入到第几个候选位置
local MAX_BUFFER = 50

return function(input)
    local buffered = {}
    local first_len, done, pos = nil, 0, 0
    for cand in input:iter() do
        pos = pos + 1
        local len = utf8.len(cand.text) or 0
        if pos == 1 then first_len = len end

        local promote = pos >= IDX and len > first_len and not cand.text:find('[%a%d]')
        if pos < IDX or promote then
            yield(cand)
            if promote then
                done = done + 1
                if done == COUNT then break end
            end
        else
            buffered[#buffered + 1] = cand
            if #buffered > MAX_BUFFER then break end
        end
    end
    for _, cand in ipairs(buffered) do yield(cand) end
    for cand in input:iter() do yield(cand) end
end
