-- 以词定字，[ ] 取首字/末字
local FIRST_KEY = 'bracketleft'
local LAST_KEY = 'bracketright'

return function(key, env)
    if key:release() then return 2 end

    local repr = key:repr()
    if repr ~= FIRST_KEY and repr ~= LAST_KEY then return 2 end

    local ctx = env.engine.context
    if not ctx:is_composing() and not ctx:has_menu() then return 2 end

    local selected = ctx:get_selected_candidate()
    local text = selected and selected.text or ctx.input
    if not text or text == '' then return 2 end

    if (utf8.len(text) or 0) > 1 then
        text = repr == FIRST_KEY and text:sub(1, utf8.offset(text, 2) - 1)
            or text:sub(utf8.offset(text, -1))
    end
    env.engine:commit_text(text)
    ctx:clear()
    return 1
end
