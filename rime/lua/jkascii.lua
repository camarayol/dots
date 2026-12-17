-- non-ascii 模式下输入 jk 时自动切换到 ascii 模式并上屏已键入的原始输入
-- 由于 Squirrel 无法检测 KeyUp 事件并且 KeyDown 事件在 speller processor 中会被消费掉
-- 所以跨平台方案需要将该引擎注册在 speller processor 之前并且通过 KeyDown 事件处理逻辑

local function processor(key, env)
    local ctx = env.engine.context
    if ctx:get_option('ascii_mode') or key:release() then return 2 end

    if key:repr() == 'k' and ctx.input:sub(-1) == 'j' then
        env.engine:commit_text(ctx.input .. 'k')
        ctx:clear()
        ctx:set_option('ascii_mode', true)
        return 1
    end

    return 2
end

return processor
