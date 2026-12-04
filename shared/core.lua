-- RM Ped Scale | Author: https://redmorrow.com/
-- (c) 2026 RedMorrow. All rights reserved.

RMScale = RMScale or {}
RMScale.Phrases = RMScale.Phrases or {}
RMScale.RESOURCE = GetCurrentResourceName()

local Settings = RMScale.Settings

-- Some RedM natives return 0 for false, which is truthy in Lua
function RMScale.yes(v)
    return v ~= nil and v ~= false and v ~= 0
end

-- Statures

local Measure = {}
RMScale.Measure = Measure

function Measure.bound(value, lo, hi, fallback)
    value = tonumber(value)
    if not value or value ~= value then return fallback end -- NaN guard
    if value < lo then return lo end
    if value > hi then return hi end
    return value
end

function Measure.snap(value, step)
    step = step or Settings.Stature.step or 0.005
    return math.floor(value / step + 0.5) * step
end

function Measure.window(isStaff)
    local s = Settings.Stature
    if isStaff then
        return math.min(s.staffMin, s.min), math.max(s.staffMax, s.max)
    end
    local lo, hi = s.min, s.max
    if lo > hi then lo, hi = hi, lo end
    return lo, hi
end

-- Clamp and snap inside the player or staff range
function Measure.settle(value, isStaff, fallback)
    local lo, hi = Measure.window(isStaff)
    local v = Measure.bound(value, lo, hi, fallback)
    if not v then return nil end
    return Measure.bound(Measure.snap(v), lo, hi, v)
end

function Measure.baseCm(isMale)
    local b = Settings.Stature.baseCm or {}
    if isMale == false then return tonumber(b.female) or 170 end
    return tonumber(b.male) or 180
end

function Measure.toCm(scale, isMale)
    return scale * Measure.baseCm(isMale)
end

function Measure.fromCm(cm, isMale)
    return cm / Measure.baseCm(isMale)
end

function Measure.same(a, b)
    return math.abs((a or 1.0) - (b or 1.0)) < 0.0005
end

-- "180 cm" or "5' 11"" for console and notifications
function Measure.describe(scale, isMale, unit)
    local cm = Measure.toCm(scale, isMale)
    if unit == 'metric' then
        return ('%d cm'):format(math.floor(cm + 0.5))
    end
    local inches = math.floor(cm / 2.54 + 0.5)
    return ("%d' %d\""):format(inches // 12, inches % 12)
end

-- Phrases

local function lookup(tbl, path)
    local node = tbl
    for part in path:gmatch('[^%.]+') do
        if type(node) ~= 'table' then return nil end
        node = node[part]
    end
    return node
end

-- Active language, then English, then the key itself
function RMScale.Say(key, ...)
    local active = RMScale.Phrases[Settings.Language] or {}
    local text = lookup(active, key) or lookup(RMScale.Phrases.en or {}, key) or key
    if select('#', ...) > 0 and type(text) == 'string' then
        local ok, out = pcall(string.format, text, ...)
        if ok then return out end
    end
    return text
end

-- Full phrase table for the UI (active language over English)
function RMScale.PhraseBook()
    local function merge(dst, src)
        for k, v in pairs(src or {}) do
            if type(v) == 'table' then
                dst[k] = type(dst[k]) == 'table' and dst[k] or {}
                merge(dst[k], v)
            else
                dst[k] = v
            end
        end
        return dst
    end
    local book = merge({}, RMScale.Phrases.en)
    if Settings.Language ~= 'en' then merge(book, RMScale.Phrases[Settings.Language]) end
    return book
end

-- Logging

function RMScale.trace(fmt, ...)
    if not Settings.Debug then return end
    print(('^3[rm_pedscale]^7 ' .. fmt):format(...))
end

function RMScale.warn(fmt, ...)
    print(('^1[rm_pedscale]^7 ' .. fmt):format(...))
end
