--[[
    FRAMEZERO BRIDGE - PREFERÊNCIAS (CLIENTE) / PREFERENCES (CLIENT)

    [PT] Preferências persistentes do jogador via KVP do FiveM.
    [EN] Persistent player preferences stored through FiveM KVP.
]]

framezero = framezero or {}
framezero.Prefs = framezero.Prefs or {}

local function kvpKey(key)
    return ("fz_pref:%s"):format(tostring(key))
end

function framezero.Prefs.Get(key, default)
    local raw = GetResourceKvpString(kvpKey(key))
    if not raw then return default end
    local ok, val = pcall(json.decode, raw)
    if ok and val ~= nil then return val end
    return raw
end

function framezero.Prefs.Set(key, value)
    if type(key) ~= "string" or key == "" then return false end
    local encoded = json.encode(value)
    if not encoded then return false end
    SetResourceKvp(kvpKey(key), encoded)
    return true
end

function framezero.Prefs.Delete(key)
    DeleteResourceKvp(kvpKey(key))
    return true
end
