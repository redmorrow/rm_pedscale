-- RM Ped Scale | Author: https://redmorrow.com/
-- (c) 2026 RedMorrow. All rights reserved.

-- One entry per character in the resource KVP store (no database needed):
--   stature:<characterKey> -> {"s":1.045,"t":1764800000,"by":"self"}

local Ledger = {}
RMScale.Ledger = Ledger

local PREFIX = 'stature:'

function Ledger.read(key)
    if not key then return nil end
    local raw = GetResourceKvpString(PREFIX .. key)
    if not raw or raw == '' then return nil end

    local ok, entry = pcall(json.decode, raw)
    if ok and type(entry) == 'table' and tonumber(entry.s) then
        entry.s = tonumber(entry.s)
        return entry
    end
    local n = tonumber(raw) -- bare number written by hand
    return n and { s = n } or nil
end

function Ledger.write(key, scale, by)
    if not key then return end
    SetResourceKvp(PREFIX .. key, json.encode({
        s  = tonumber(('%.4f'):format(scale)),
        t  = os.time(),
        by = by or 'self',
    }))
end

function Ledger.erase(key)
    if not key then return end
    DeleteResourceKvp(PREFIX .. key)
end

function Ledger.count()
    local handle = StartFindKvp(PREFIX)
    if not handle or handle == -1 then return 0 end
    local n = 0
    while FindKvp(handle) do n = n + 1 end
    EndFindKvp(handle)
    return n
end
