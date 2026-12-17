-- 自动大写英文词汇
-- 输入首字母大写 → 首字母大写；输入前两个及以上字母大写 → 全大写
return function(input, env)
    local code = env.engine.context.input
    local all_upper = #code > 1 and code:match('^%u%u') ~= nil
    local title = not all_upper and #code > 1 and code:match('^%u') ~= nil
    if not all_upper and not title then
        for cand in input:iter() do yield(cand) end
        return
    end

    local pure_code = code:gsub('[%s%p]', '')
    for cand in input:iter() do
        local text = cand.text
        local pure_text = text:gsub('[%s%p]', '')
        local skip = text:find('[^%w%p]')                        -- 含中文或空白
            or pure_text:sub(1, #code) == code                   -- 候选以输入码开头
            or (cand.type ~= 'completion' and pure_code:lower() ~= pure_text:lower())
        if skip then
            yield(cand)
        elseif all_upper then
            yield(Candidate(cand.type, 0, #code, text:upper(), cand.comment))
        else
            yield(Candidate(cand.type, 0, #code, text:gsub('^%a', string.upper), cand.comment))
        end
    end
end
