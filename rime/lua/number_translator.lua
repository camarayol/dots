-- 数字、金额大写（R 开头）
-- 触发前缀需与 schema 中 recognizer/patterns/number 保持一致
local KEYWORD = 'R'

local DIGITS = {
    { '〇', '一', '二', '三', '四', '五', '六', '七', '八', '九' },
    { '零', '壹', '贰', '叁', '肆', '伍', '陆', '柒', '捌', '玖' },
}

local UNITS = { { '', '十', '百', '千' }, { '', '拾', '佰', '仟' } }

local BIG = { { '万', '亿' }, { '萬', '億' } }

local POS = { '角', '分', '厘', '毫' }

-- 四位一组转换为中文
local function group4(s, d, u)
    local out, zero = {}, false
    for i = 1, 4 do
        local n = s:byte(i) - 48
        if n == 0 then
            zero = true
        else
            if zero and #out > 0 then out[#out + 1] = d[1] end
            zero = false
            out[#out + 1] = d[n + 1] .. u[5 - i]
        end
    end
    return table.concat(out)
end

-- 整数部分转中文，最多 12 位
local function int2cn(int, upper)
    if #int > 12 then return end
    local d, u, big = DIGITS[upper + 1], UNITS[upper + 1], BIG[upper + 1]
    int = ('0'):rep((4 - #int % 4) % 4) .. int
    local groups = #int / 4
    local out, zero = {}, false
    for gi = 1, groups do
        local s = int:sub(gi * 4 - 3, gi * 4)
        local g = group4(s, d, u)
        if g == '' then
            zero = #out > 0
        else
            if #out > 0 and (zero or s:byte(1) == 48) then out[#out + 1] = d[1] end
            zero = false
            out[#out + 1] = g .. (big[groups - gi] or '')
        end
    end
    local text = table.concat(out)
    if text == '' then return d[1] end
    if upper == 0 then text = text:gsub('^一十', '十') end
    return text
end

-- 小数逐位转换
local function dec2cn(dec, upper)
    local d = DIGITS[upper + 1]
    local out = {}
    for i = 1, #dec do out[#out + 1] = d[dec:byte(i) - 47] end
    return (table.concat(out):gsub(d[1] .. d[1] .. '+', d[1]))
end

-- 金额小数部分
local function money_dec(dec, upper)
    local d = DIGITS[upper + 1]
    dec = dec:sub(1, 4):gsub('0+$', '')
    if dec == '' then return '整' end
    local out = {}
    for i = 1, #dec do
        local n = dec:byte(i) - 48
        out[#out + 1] = n == 0 and d[1] or (d[n + 1] .. POS[i])
    end
    return (table.concat(out):gsub(d[1] .. d[1] .. '+', d[1]))
end

return function(input, seg)
    if input:sub(1, 1) ~= KEYWORD then return end
    local num = input:sub(2)
    if not num:match('^%d*%.?%d*$') or not num:find('%d') then return end

    local int, dec = num:match('^(%d*)%.?(%d*)$')
    int = int == '' and '0' or int

    local lower, upper = int2cn(int, 0), int2cn(int, 1)
    if not lower then
        yield(Candidate('number', seg.start, seg._end, '数值超限！', ''))
        return
    end

    local function add(text, comment)
        yield(Candidate('number', seg.start, seg._end, text, comment))
    end
    if num:find('.', 1, true) then
        add(lower .. '点' .. dec2cn(dec, 0), '〔数字小写〕')
        add(upper .. '点' .. dec2cn(dec, 1), '〔数字大写〕')
    else
        add(lower, '〔数字小写〕')
        add(upper, '〔数字大写〕')
    end
    add(lower .. '元' .. money_dec(dec, 0), '〔金额小写〕')
    add(upper .. '元' .. money_dec(dec, 1), '〔金额大写〕')
end
