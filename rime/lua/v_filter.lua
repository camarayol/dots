-- v 模式，单个字符候选优先
-- 英文翻译器的 initial_quality 大于 1，输入「va」时单字符候选会排在 van/vain 之后
local PREFIX = 'v'
local SPECIALS = {}
for _, s in ipairs({ '0️⃣', '1️⃣', '2️⃣', '3️⃣', '4️⃣', '5️⃣', '6️⃣', '7️⃣', '8️⃣', '9️⃣', 'Vs.' }) do
    SPECIALS[s] = true
end

return function(input, env)
    local code = env.engine.context.input
    if #code ~= 2 or code:sub(1, 1) ~= PREFIX then
        for cand in input:iter() do yield(cand) end
        return
    end

    local buffered = {}
    for cand in input:iter() do
        if SPECIALS[cand.text] or utf8.len(cand.text) == 1 then
            yield(cand)
        else
            buffered[#buffered + 1] = cand
        end
    end
    for _, cand in ipairs(buffered) do yield(cand) end
end
