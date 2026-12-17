local core = require('core')

-- 农历月份
local mons = { "正月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "冬月", "腊月" }

-- 农历日期
local days = {
    "初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
    "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
    "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十",
}

-- 天干
local tg = { "甲", "乙", "丙", "丁", "戊", "己", "庚", "辛", "壬", "癸" }

-- 地支
local dz = { "子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥" }

-- 生肖
local sx = { "鼠", "牛", "虎", "兔", "龙", "蛇", "马", "羊", "猴", "鸡", "狗", "猪" }

-- 星期
local week = { '日', '一', '二', '三', '四', '五', '六' }

-- 数字
local digits = { "〇", "一", "二", "三", "四", "五", "六", "七", "八", "九" }

-- 农历数据(1899-2108)
-- AB5(1010 1011 0101)            0                        0                      D2(0210)
-- 每个月份的天数: 0(30) 1(29)    闰月天数: 0(29) 1(30)    闰月月份: 0(无闰月)    春节日期: 2月10日
local lunar_data = {
    "AB500D2", "4BD0883", "4AE00DB", "A5700D0", "54D0581", "D2600D8", "D9500CC", "655147D", "56A00D5", "9AD00CA",
    "55D027A", "4AE00D2", "A5B0682", "A4D00DA", "D2500CE", "D25157E", "B5500D6", "56A00CC", "ADA027B", "95B00D3",
    "49717C9", "49B00DC", "A4B00D0", "B4B0580", "6A500D8", "6D400CD", "AB5147C", "2B600D5", "95700CA", "52F027B",
    "49700D2", "6560682", "D4A00D9", "EA500CE", "6A9157E", "5AD00D6", "2B600CC", "86E137C", "92E00D3", "C8D1783",
    "C9500DB", "D4A00D0", "D8A167F", "B5500D7", "56A00CD", "A5B147D", "25D00D5", "92D00CA", "D2B027A", "A9500D2",
    "B550781", "6CA00D9", "B5500CE", "535157F", "4DA00D6", "A5B00CB", "457037C", "52B00D4", "A9A0883", "E9500DA",
    "6AA00D0", "AEA0680", "AB500D7", "4B600CD", "AAE047D", "A5700D5", "52600CA", "F260379", "D9500D1", "5B50782",
    "56A00D9", "96D00CE", "4DD057F", "4AD00D7", "A4D00CB", "D4D047B", "D2500D3", "D550883", "B5400DA", "B6A00CF",
    "95A1680", "95B00D8", "49B00CD", "A97047D", "A4B00D5", "B270ACA", "6A500DC", "6D400D1", "AF40681", "AB600D9",
    "93700CE", "4AF057F", "49700D7", "64B00CC", "74A037B", "EA500D2", "6B50883", "5AC00DB", "AB600CF", "96D0580",
    "92E00D8", "C9600CD", "D95047C", "D4A00D4", "DA500C9", "755027A", "56A00D1", "ABB0781", "25D00DA", "92D00CF",
    "CAB057E", "A9500D6", "B4A00CB", "BAA047B", "AD500D2", "55D0983", "4BA00DB", "A5B00D0", "5171680", "52B00D8",
    "A9300CD", "795047D", "6AA00D4", "AD500C9", "5B5027A", "4B600D2", "96E0681", "A4E00D9", "D2600CE", "EA6057E",
    "D5300D5", "5AA00CB", "76A037B", "96D00D3", "4AB0B83", "4AD00DB", "A4D00D0", "D0B1680", "D2500D7", "D5200CC",
    "DD4057C", "B5A00D4", "56D00C9", "55B027A", "49B00D2", "A570782", "A4B00D9", "AA500CE", "B25157E", "6D200D6",
    "ADA00CA", "4B6137B", "93700D3", "49F08C9", "49700DB", "64B00D0", "68A1680", "EA500D7", "6AA00CC", "A6C147C",
    "AAE00D4", "92E00CA", "D2E0379", "C9600D1", "D550781", "D4A00D9", "DA400CD", "5D5057E", "56A00D6", "A6C00CB",
    "55D047B", "52D00D3", "A9B0883", "A9500DB", "B4A00CF", "B6A067F", "AD500D7", "55A00CD", "ABA047C", "A5A00D4",
    "52B00CA", "B27037A", "69300D1", "7330781", "6AA00D9", "AD500CE", "4B5157E", "4B600D6", "A5700CB", "54E047C",
    "D1600D2", "E960882", "D5200DA", "DAA00CF", "6AA167F", "56D00D7", "4AE00CD", "A9D047D", "A2D00D4", "D1500C9",
    "F250279", "D5200D1", "D720781", "B5A00D9", "55D00CF", "4DB0580", "49B00D7", "A4B00CC", "D4B047C", "AA500D4",
}

local function days_from_civil(y, m, d)
    if m <= 2 then y = y - 1 end
    local era, yoe = math.floor(y / 400), y % 400
    local doy = math.floor((153 * (m + (m > 2 and -3 or 9)) + 2) / 5) + d - 1
    return era * 146097 + yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy - 719468
end

local function date_to_lunar(s)
    s = tostring(s)
    if #s ~= 8 or not s:match('^%d+$') then return end
    local y, m, d = tonumber(s:sub(1, 4)), tonumber(s:sub(5, 6)), tonumber(s:sub(7, 8))
    local md = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
    if y % 4 == 0 and y % 100 ~= 0 or y % 400 == 0 then md[2] = 29 end
    if y < 1900 or y > 2108 or m < 1 or m > 12 or d < 1 or d > md[m] then return end

    local function info(i)
        local x = lunar_data[i]
        return tonumber(x:sub(1, 3), 16), tonumber(x:sub(4, 4), 16), tonumber(x:sub(5, 5), 16), tonumber(x:sub(6, 7), 16)
    end

    local idx, ly, t = y - 1900 + 2, y, days_from_civil(y, m, d)
    local mb, ld, lm, ny = info(idx)

    local nyd = days_from_civil(ly, math.floor(ny / 100), ny % 100)

    if t < nyd then
        ly, idx = y - 1, idx - 1
        mb, ld, lm, ny = info(idx)
        nyd = days_from_civil(ly, math.floor(ny / 100), ny % 100)
    end

    local off, mo, da, is_leap = t - nyd, 0, 0, false
    for mm = 1, 12 do
        local day = 29 + math.floor(mb / 2 ^ (12 - mm)) % 2
        if off < day then
            mo, da, is_leap = mm, off + 1, false; break
        end

        off = off - day

        if mm == lm then
            local l = 29 + ld
            if off < l then
                mo, da, is_leap = mm, off + 1, true; break
            end
            off = off - l
        end
    end

    if not da then return end

    local a = string.format('%s年%s%s%s',
        tostring(ly):gsub('%d', function(c) return digits[tonumber(c) + 1] end),
        is_leap and '闰' or '', mons[mo], days[da]
    )

    local b = string.format('%s%s%s年%s%s%s',
        tg[(ly - 4) % 10 + 1], dz[(ly - 4) % 12 + 1], sx[(ly - 4) % 12 + 1],
        is_leap and '闰' or '', mons[mo], days[da]
    )
    return a, b
end

local function translator(input, seg)
    -- datetime
    if input == 'dt' then
        core.yield_candidate(seg, os.date('%Y-%m-%d %H:%M:%S'))
        core.yield_candidate(seg, os.date('%Y%m%d%H%M%S'))
        return
    end

    -- time
    if input == 'tm' then
        core.yield_candidate(seg, os.date('%H:%M'))
        core.yield_candidate(seg, os.date('%H:%M:%S'))
        return
    end

    -- timestamp
    if input == 'ts' then
        core.yield_candidate(seg, tostring(os.time()))
        return
    end

    -- week
    if input == 'wk' then
        core.yield_candidate(seg, '星期' .. week[tonumber(os.date('%w')) + 1])
        return
    end

    -- lunar
    if input == 'nl' or seg:has_tag('lunar') then
        local date = input == 'nl' and tostring(os.date('%Y%m%d')) or input:sub(2)
        if not date:match('^%d+$') then return end

        if #date <= 8 then
            date = date .. string.rep('0', 8 - #date)
            date = date:sub(1, 4) ..
                string.format('%02d%02d', math.max(tonumber(date:sub(5, 6)) or 0, 1),
                    math.max(tonumber(date:sub(7, 8)) or 0, 1))
        end

        local a, b = date_to_lunar(date)

        if a and b then
            core.yield_candidate(seg, a)
            core.yield_candidate(seg, b)
        end

        return
    end
end

return translator
