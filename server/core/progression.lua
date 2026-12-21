--[[
    FRAMEZERO BRIDGE - PROGRESSÃO / PROGRESSION

    [PT] Coins (moeda VIP), Leveling (XP e nível) e Prefs (preferências por jogador). Hoje em memória,
         com override via framezero.Custom.
    [EN] Coins (VIP currency), Leveling (XP and level) and Prefs (per-player preferences). Currently in
         memory, overridable through framezero.Custom.
]]

framezero = framezero or {}
framezero.Coins = framezero.Coins or {}
framezero.Leveling = framezero.Leveling or {}
framezero.Prefs = framezero.Prefs or {}

local coinsMem = {}
local xpMem = {}
local prefsMem = {}

local function charId(src)
    return framezero.API and framezero.API.GetPlayerId(src) or tostring(src)
end

-- Coins / VIP currency (pode ser sobrescrito via framezero.Custom / overridable via framezero.Custom)
function framezero.Coins.Get(src)
    local id = charId(src)
    return tonumber(coinsMem[id]) or 0
end

function framezero.Coins.Add(src, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end
    local id = charId(src)
    coinsMem[id] = (tonumber(coinsMem[id]) or 0) + amount
    return true, coinsMem[id]
end

function framezero.Coins.Remove(src, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end
    local id = charId(src)
    local cur = tonumber(coinsMem[id]) or 0
    if cur < amount then return false end
    coinsMem[id] = cur - amount
    return true, coinsMem[id]
end

-- Leveling / XP (1000 XP por nível por padrão / 1000 XP per level by default)
function framezero.Leveling.GetXP(src, skill)
    local id = charId(src)
    local bucket = xpMem[id]
    return bucket and (tonumber(bucket[skill or "global"]) or 0) or 0
end

function framezero.Leveling.GetLevel(src, skill, xpPerLevel)
    local xp = framezero.Leveling.GetXP(src, skill)
    local step = math.max(1, tonumber(xpPerLevel) or 1000)
    return math.floor(xp / step) + 1, xp % step
end

function framezero.Leveling.AddXP(src, amount, skill)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end
    local id = charId(src)
    local key = skill or "global"
    xpMem[id] = xpMem[id] or {}
    xpMem[id][key] = (tonumber(xpMem[id][key]) or 0) + amount
    return true, xpMem[id][key]
end

-- Prefs / Preferências por jogador (server memory cache / per-player preferences)
function framezero.Prefs.Get(src, key, default)
    local id = charId(src)
    local p = prefsMem[id]
    if p and p[key] ~= nil then return p[key] end
    return default
end

function framezero.Prefs.Set(src, key, value)
    if type(key) ~= "string" then return false end
    local id = charId(src)
    prefsMem[id] = prefsMem[id] or {}
    prefsMem[id][key] = value
    return true
end
