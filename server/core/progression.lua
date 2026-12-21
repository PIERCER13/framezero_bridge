--[[
    FRAMEZERO BRIDGE - PROGRESSÃO / PROGRESSION

    [PT] Coins (moeda VIP), Leveling (XP e nível) e Prefs (preferências por jogador). Os dados ficam em
         cache e são gravados no banco (framezero_coins, framezero_xp, framezero_prefs) a cada
         Config.Persistence.FlushSeconds, ao sair do jogador e ao parar a resource. Sem banco, ou com
         Config.Persistence.Enabled = false, tudo continua só em memória como antes.
    [EN] Coins (VIP currency), Leveling (XP and level) and Prefs (per-player preferences). Data is cached
         and written to the database (framezero_coins, framezero_xp, framezero_prefs) every
         Config.Persistence.FlushSeconds, when the player leaves and when the resource stops. Without a
         database, or with Config.Persistence.Enabled = false, everything stays in memory as before.
]]

framezero = framezero or {}
framezero.Coins = framezero.Coins or {}
framezero.Leveling = framezero.Leveling or {}
framezero.Prefs = framezero.Prefs or {}
framezero.Progression = framezero.Progression or {}

local coinsMem = {}
local xpMem = {}
local prefsMem = {}

-- Estado de carga por dono: nil = não carregado, "loading", true / load state per owner
local loaded = { coins = {}, xp = {}, prefs = {} }
-- Pendências de gravação / Pending writes
local dirtyCoins, dirtyXp, dirtyPrefs = {}, {}, {}
local idBySrc = {}
local flushing = false

local function charId(src)
    local id = framezero.API and framezero.API.GetPlayerId(src) or tostring(src)
    if id ~= nil then idBySrc[tonumber(src) or src] = tostring(id) end
    return id and tostring(id) or tostring(src)
end

-- Banco disponível e persistência ligada? / Database available and persistence on?
local function dbReady()
    if not framezero.Migrations or not framezero.Migrations.PersistenceEnabled() then return false end
    return framezero.Migrations.EnsureCore() == true
end

-- Carrega uma vez por dono; chamadas simultâneas esperam / Loads once per owner; concurrent calls wait.
local function ensureLoaded(kind, id, loader)
    local state = loaded[kind][id]
    if state == true then return end
    if state == "loading" then
        local waited = 0
        while loaded[kind][id] == "loading" and waited < 5000 do
            Wait(5)
            waited = waited + 5
        end
        return
    end
    loaded[kind][id] = "loading"
    local ok = false
    if dbReady() then
        ok = pcall(loader, id)
    end
    -- Falha de banco: segue em memória, sem sobrescrever depois / DB failure: keep memory, never overwrite later
    loaded[kind][id] = true
    return ok
end

local function loadCoins(id)
    ensureLoaded("coins", id, function(owner)
        local v = framezero.DB.Scalar("SELECT `amount` FROM `framezero_coins` WHERE `owner` = ?", { owner })
        if tonumber(v) then coinsMem[owner] = tonumber(v) end
    end)
end

local function loadXp(id)
    ensureLoaded("xp", id, function(owner)
        local rows = framezero.DB.Query("SELECT `skill`, `xp` FROM `framezero_xp` WHERE `owner` = ?", { owner })
        if type(rows) ~= "table" then return end
        xpMem[owner] = xpMem[owner] or {}
        for _, r in ipairs(rows) do
            if r.skill and xpMem[owner][r.skill] == nil then xpMem[owner][r.skill] = tonumber(r.xp) or 0 end
        end
    end)
end

local function loadPrefs(id)
    ensureLoaded("prefs", id, function(owner)
        local rows = framezero.DB.Query("SELECT `pref_key`, `pref_value` FROM `framezero_prefs` WHERE `owner` = ?", { owner })
        if type(rows) ~= "table" then return end
        prefsMem[owner] = prefsMem[owner] or {}
        for _, r in ipairs(rows) do
            if r.pref_key and prefsMem[owner][r.pref_key] == nil and r.pref_value then
                local ok, decoded = pcall(json.decode, r.pref_value)
                if ok and type(decoded) == "table" then prefsMem[owner][r.pref_key] = decoded.v end
            end
        end
    end)
end

-- Grava tudo que está pendente. Tira uma "foto" antes, então nada se perde se o jogador sair no meio.
-- Writes everything pending. Takes a snapshot first, so nothing is lost if the player leaves mid-flush.
function framezero.Progression.Flush()
    while flushing do Wait(10) end
    if not next(dirtyCoins) and not next(dirtyXp) and not next(dirtyPrefs) then return true end
    if not dbReady() then return false end

    flushing = true
    local ops = {}
    for id in pairs(dirtyCoins) do
        ops[#ops + 1] = { "INSERT INTO `framezero_coins` (`owner`, `amount`) VALUES (?, ?) ON DUPLICATE KEY UPDATE `amount` = VALUES(`amount`)", { id, coinsMem[id] or 0 }, "coins", id }
    end
    for id, skills in pairs(dirtyXp) do
        for skill in pairs(skills) do
            ops[#ops + 1] = { "INSERT INTO `framezero_xp` (`owner`, `skill`, `xp`) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE `xp` = VALUES(`xp`)", { id, skill, xpMem[id] and xpMem[id][skill] or 0 }, "xp", id, skill }
        end
    end
    for id, keys in pairs(dirtyPrefs) do
        for key in pairs(keys) do
            local value = prefsMem[id] and prefsMem[id][key]
            if value == nil then
                ops[#ops + 1] = { "DELETE FROM `framezero_prefs` WHERE `owner` = ? AND `pref_key` = ?", { id, key }, "prefs", id, key }
            else
                local okEnc, enc = pcall(json.encode, { v = value })
                if okEnc then
                    ops[#ops + 1] = { "INSERT INTO `framezero_prefs` (`owner`, `pref_key`, `pref_value`) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE `pref_value` = VALUES(`pref_value`)", { id, key, enc }, "prefs", id, key }
                end
            end
        end
    end
    dirtyCoins, dirtyXp, dirtyPrefs = {}, {}, {}

    local allOk = true
    for _, op in ipairs(ops) do
        local ok = pcall(framezero.DB.Execute, op[1], op[2])
        if not ok then
            allOk = false
            -- Falhou: marca de novo para tentar no próximo ciclo / Failed: mark again to retry next cycle
            if op[3] == "coins" then dirtyCoins[op[4]] = true
            elseif op[3] == "xp" then dirtyXp[op[4]] = dirtyXp[op[4]] or {}; dirtyXp[op[4]][op[5]] = true
            else dirtyPrefs[op[4]] = dirtyPrefs[op[4]] or {}; dirtyPrefs[op[4]][op[5]] = true end
        end
    end
    flushing = false
    return allOk
end

function framezero.Progression.IsPersistent()
    return framezero.Migrations ~= nil and framezero.Migrations.Applied("framezero_core_v1")
        and framezero.Migrations.PersistenceEnabled()
end

-- Coins / VIP currency (pode ser sobrescrito via framezero.Custom / overridable via framezero.Custom)
function framezero.Coins.Get(src)
    local id = charId(src)
    loadCoins(id)
    return tonumber(coinsMem[id]) or 0
end

function framezero.Coins.Add(src, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end
    local id = charId(src)
    loadCoins(id)
    coinsMem[id] = (tonumber(coinsMem[id]) or 0) + amount
    dirtyCoins[id] = true
    return true, coinsMem[id]
end

function framezero.Coins.Remove(src, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end
    local id = charId(src)
    loadCoins(id)
    local cur = tonumber(coinsMem[id]) or 0
    if cur < amount then return false end
    coinsMem[id] = cur - amount
    dirtyCoins[id] = true
    return true, coinsMem[id]
end

-- Leveling / XP (1000 XP por nível por padrão / 1000 XP per level by default)
function framezero.Leveling.GetXP(src, skill)
    local id = charId(src)
    loadXp(id)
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
    loadXp(id)
    local key = skill or "global"
    xpMem[id] = xpMem[id] or {}
    xpMem[id][key] = (tonumber(xpMem[id][key]) or 0) + amount
    dirtyXp[id] = dirtyXp[id] or {}
    dirtyXp[id][key] = true
    return true, xpMem[id][key]
end

-- Prefs / Preferências por jogador (cache no servidor + banco / server cache + database)
function framezero.Prefs.Get(src, key, default)
    local id = charId(src)
    loadPrefs(id)
    local p = prefsMem[id]
    if p and p[key] ~= nil then return p[key] end
    return default
end

--- value = nil apaga a preferência / value = nil deletes the preference.
function framezero.Prefs.Set(src, key, value)
    if type(key) ~= "string" or #key > 96 then return false end
    local id = charId(src)
    loadPrefs(id)
    prefsMem[id] = prefsMem[id] or {}
    prefsMem[id][key] = value
    dirtyPrefs[id] = dirtyPrefs[id] or {}
    dirtyPrefs[id][key] = true
    return true
end

-- Ciclo de gravação / Flush cycle
CreateThread(function()
    while true do
        local seconds = math.max(5, tonumber(Config.Persistence and Config.Persistence.FlushSeconds) or 30)
        Wait(seconds * 1000)
        pcall(framezero.Progression.Flush)
    end
end)

-- Jogador saiu: grava e libera o cache dele / Player left: flush and free its cache
AddEventHandler("playerDropped", function()
    local src = tonumber(source)
    local id = src and idBySrc[src]
    idBySrc[src or 0] = nil
    CreateThread(function()
        pcall(framezero.Progression.Flush)
        if id then
            coinsMem[id], xpMem[id], prefsMem[id] = nil, nil, nil
            loaded.coins[id], loaded.xp[id], loaded.prefs[id] = nil, nil, nil
        end
    end)
end)

AddEventHandler("onResourceStop", function(res)
    if res == framezero.Resource then pcall(framezero.Progression.Flush) end
end)

-- Desligamento pelo txAdmin / txAdmin shutdown
AddEventHandler("txAdmin:events:serverShuttingDown", function()
    pcall(framezero.Progression.Flush)
end)
