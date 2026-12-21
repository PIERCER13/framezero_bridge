--[[
    FRAMEZERO BRIDGE - UTILITÁRIOS COMPARTILHADOS / SHARED UTILITIES

    [PT] Moeda, grid/zonas, CDN, cache em memória e locks.
    [EN] Currency, grid/zones, CDN, memory cache and locks.
]]

framezero = framezero or {}
framezero.Utils = framezero.Utils or {}

--- Formata valor monetário / Formats a currency amount: FormatCurrency(1250000, "R$", ".") -> "R$ 1.250.000"
function framezero.Utils.FormatCurrency(amount, symbol, sep)
    local n = tonumber(amount) or 0
    local negative = n < 0
    n = math.floor(math.abs(n) + 0.5)
    symbol = symbol or "$"
    sep = sep or (Config.Locale == "pt-br" and "." or ",")
    local formatted = tostring(n):reverse():gsub("(%d%d%d)", "%1" .. sep):reverse()
    if formatted:sub(1, 1) == sep then formatted = formatted:sub(2) end
    if negative then
        return ("-%s %s"):format(symbol, formatted)
    end
    return ("%s %s"):format(symbol, formatted)
end

--- Retorna a URL nui:// padrão para assets/imagens / Returns the standard nui:// URL for assets or item images.
function framezero.Utils.CdnUrl(path, resource)
    if type(path) ~= "string" or path == "" then return nil end
    if path:find("^https?://") or path:find("^nui://") then return path end
    resource = resource or framezero.Resource
    path = path:gsub("^/+", "")
    return ("nui://%s/%s"):format(resource, path)
end

--- GridZone: particionamento espacial leve / lightweight spatial partitioning for proximity checks.
function framezero.Utils.GetGridCell(coords, cellSize)
    local size = tonumber(cellSize) or 100.0
    local cx = math.floor((coords.x or 0.0) / size)
    local cy = math.floor((coords.y or 0.0) / size)
    return ("%d:%d"):format(cx, cy), cx, cy
end

function framezero.Utils.GetNearbyCells(coords, cellSize, radiusCells)
    local size = tonumber(cellSize) or 100.0
    local r = math.max(0, math.floor(tonumber(radiusCells) or 1))
    local _, cx, cy = framezero.Utils.GetGridCell(coords, size)
    local cells = {}
    for dx = -r, r do
        for dy = -r, r do
            cells[#cells + 1] = ("%d:%d"):format(cx + dx, cy + dy)
        end
    end
    return cells
end

--- MemoryCache com TTL em ms / MemoryCache with TTL in ms.
function framezero.Utils.CreateCache(defaultTtlMs)
    local store = {}
    local ttlDefault = tonumber(defaultTtlMs) or 30000

    local function now()
        return GetGameTimer()
    end

    return {
        get = function(key)
            local entry = store[key]
            if not entry then return nil end
            if entry.expires and now() > entry.expires then
                store[key] = nil
                return nil
            end
            return entry.value
        end,
        set = function(key, value, ttlMs)
            local ttl = tonumber(ttlMs) or ttlDefault
            store[key] = {
                value = value,
                expires = ttl > 0 and (now() + ttl) or nil,
            }
            return value
        end,
        delete = function(key)
            store[key] = nil
        end,
        clear = function()
            store = {}
        end,
    }
end

--- Locks por chave para evitar race conditions / Per-key locks to prevent race conditions.
local activeLocks = {}

function framezero.Utils.IsLocked(key)
    return activeLocks[key] == true
end

function framezero.Utils.WithLock(key, fn)
    if activeLocks[key] then return false, "locked" end
    activeLocks[key] = true
    local ok, r1, r2, r3 = pcall(fn)
    activeLocks[key] = nil
    if not ok then
        framezero.Log("error", "WithLock('%s'): %s", tostring(key), tostring(r1))
        return false, r1
    end
    return r1, r2, r3
end
