-- 辅码查字（以辅码过滤候选）
-- 原脚本：https://github.com/mirtlecn/rime-radical-pinyin/blob/master/search.lua.md
local SCHEMA = 'radical'      -- 辅码查字使用的方案
local LIMIT = 1000            -- 词库查询上限
local KEY = '`'               -- 辅码引导符号
local CODE_PATTERN = '[a-z;]' -- 选词时保留引导码的辅码匹配规则
local TAGS = { 'abc' }        -- 参与的 segment tag

local function split_key(s)
    local pos = s:find(KEY, 1, true)
    if not pos then return end
    return s:sub(1, pos - 1), s:sub(pos + #KEY)
end

local function lookup(mem, fuma)
    local set = {}
    if mem:dict_lookup(fuma, true, LIMIT) then
        for entry in mem:iter_dict() do set[entry.text] = true end
    end
    return set
end

local M = {}

function M.init(env)
    local translators = env.engine.schema.config:get_list('engine/translators')
    local has_script = false
    for i = 0, translators.size - 1 do
        if translators:get_value_at(i).value == 'script_translator' then
            has_script = true
            break
        end
    end
    if not has_script then
        log.error('[search.lua]: script_translator not found in engine/translators')
        return
    end

    env.search = Memory(env.engine, Schema(SCHEMA))
    if not env.search then
        log.error('[search.lua]: schema not found: ' .. SCHEMA)
        return
    end
    env.lookup = true

    local ctx = env.engine.context
    env.commit_notifier = ctx.commit_notifier:connect(function(c)
        if env.selected then
            c.commit_history:push('search.lua', c:get_commit_text())
            env.selected = false
        end
    end)

    -- 接管选词逻辑：是词组则保留引导码，否则直接上屏
    env.notifier = ctx.select_notifier:connect(function(c)
        local code = split_key(c.input)
        if not code or code == '' then return end
        local edit = split_key(c:get_preedit().text)
        env.selected = true
        if edit and edit:match(CODE_PATTERN) then
            c.input = code .. KEY
        else
            c.input = code
            c:commit()
        end
    end)
end

function M.func(input, env)
    local code, fuma = split_key(env.engine.context.input)
    if not env.lookup or not code or code == '' or fuma == '' then
        for cand in input:iter() do yield(cand) end
        return
    end

    local single_first = env.engine.context:get_option('search_single_char')
    local dict = lookup(env.search, fuma)
    local delayed = {}
    for cand in input:iter() do
        if cand.type ~= 'sentence' then
            local text = cand.text
            local len = utf8.len(text) or 0
            if len > 1 then text = text:sub(1, utf8.offset(text, 2) - 1) end
            if dict[text] then
                if single_first and len > 1 then
                    delayed[#delayed + 1] = cand
                else
                    yield(cand)
                end
            end
        end
    end
    for _, cand in ipairs(delayed) do yield(cand) end
end

function M.tags_match(seg)
    for _, tag in ipairs(TAGS) do
        if seg.tags[tag] then return true end
    end
    return false
end

function M.fini(env)
    if env.notifier then env.notifier:disconnect() env.notifier = nil end
    if env.commit_notifier then env.commit_notifier:disconnect() env.commit_notifier = nil end
    if env.search then
        if env.search.disconnect then env.search:disconnect() end
        env.search = nil
    end
end

return M
