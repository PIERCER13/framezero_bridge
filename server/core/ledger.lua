--[[
    FRAMEZERO BRIDGE - EXTRATO (LEDGER) / LEDGER

    [PT] Extrato com histórico paginado, usado pelo TransferMoney e pelo dinheiro compartilhado. No
         ai-core usa o ledger nativo; nos demais grava em framezero_ledger.
    [EN] Statement with paginated history, used by TransferMoney and shared money. On ai-core it uses
         the native ledger; elsewhere it writes to framezero_ledger.
]]
-- Ledger (extrato) com histórico paginado, usado pelo TransferMoney e pelo dinheiro compartilhado.
-- No ai-core usa o ledger nativo (GetAccountHistory); nos demais grava em `framezero_ledger`.
-- Ledger (statement) with paginated history, used by TransferMoney and shared money.
-- On ai-core it uses the native ledger (GetAccountHistory); on the others it writes to `framezero_ledger`.
--
-- Referência de conta (igual ao ai-core):
--   { source = 12, account = "bank" }                         -- jogador online
--   { owner = "job" | "gang" | "character", id = "police", account = "bank" }
-- Account reference (same as ai-core):
--   { source = 12, account = "bank" }                         -- online player

framezero = framezero or {}
framezero.Ledger = framezero.Ledger or {}

local Ledger = framezero.Ledger
local tableReady = false

local function enabled()
    return not (Config.Ledger and Config.Ledger.enabled == false)
end

local function aicoreNative()
    return framezero.IsStarted("ai-core") and exports["ai-core"] and true or false
end

local function ensureTable()
    if tableReady then return true end
    if not framezero.DB.WaitReady(5000) then return false end
    framezero.DB.Execute([[
        CREATE TABLE IF NOT EXISTS `framezero_ledger` (
            `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
            `owner_type` VARCHAR(16) NOT NULL,
            `owner_id` VARCHAR(64) NOT NULL,
            `account` VARCHAR(32) NOT NULL,
            `amount` BIGINT NOT NULL,
            `balance` BIGINT NULL,
            `reason` VARCHAR(255) NOT NULL,
            `actor` VARCHAR(64) NULL,
            `at` INT UNSIGNED NOT NULL,
            PRIMARY KEY (`id`),
            KEY `idx_owner` (`owner_type`, `owner_id`, `account`, `id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    tableReady = true
    return true
end

-- Normaliza a referência para (tipo, id, conta). Retorna nil se inválida.
-- Normalizes the reference to (type, id, account). Returns nil if invalid.
function Ledger.Resolve(ref)
    if type(ref) ~= "table" then return nil end
    local account = tostring(ref.account or "bank")
    if ref.source then
        local id = framezero.API and framezero.API.GetPlayerId(ref.source)
        if not id then return nil end
        return "player", id, account
    end
    if ref.owner and ref.id ~= nil then
        local t = tostring(ref.owner)
        if t ~= "job" and t ~= "gang" and t ~= "character" then return nil end
        return t, tostring(ref.id), account
    end
    return nil
end

-- Grava uma linha (assíncrono, nunca trava quem chamou). No ai-core o próprio framework já grava.
-- Writes a row (asynchronous, never blocks the caller). On ai-core the framework itself already writes.
function Ledger.Record(ref, amount, balance, reason, actor)
    if not enabled() then return end
    local ownerType, ownerId, account = Ledger.Resolve(ref)
    if not ownerType then return end
    amount = math.floor(tonumber(amount) or 0)
    reason = tostring(reason or "FrameZero"):sub(1, 255)
    actor = actor and tostring(actor):sub(1, 64) or nil
    balance = balance ~= nil and math.floor(tonumber(balance) or 0) or nil
    CreateThread(function()
        if not ensureTable() then return end
        framezero.DB.Insert(
            "INSERT INTO framezero_ledger (owner_type, owner_id, account, amount, balance, reason, actor, `at`) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
            { ownerType, ownerId, account, amount, balance, reason, actor, os.time() }
        )
    end)
end

-- Histórico paginado, do mais novo para o mais antigo.
-- query = { before = <id da última linha da página anterior>, since = <unix>, limit = 1..100 }
-- Retorna { rows = { { id, amount, balance, reason, actor, at } }, next = <id> | nil }
-- Paginated history, newest to oldest.
-- query = { before = <id of the last row of the previous page>, since = <unix>, limit = 1..100 }
-- Returns { rows = { { id, amount, balance, reason, actor, at } }, next = <id> | nil }
function Ledger.GetHistory(ref, query)
    query = type(query) == "table" and query or {}
    local limit = math.min(100, math.max(1, math.floor(tonumber(query.limit) or 25)))

    if aicoreNative() and exports["ai-core"].GetAccountHistory then
        local p = promise.new()
        local ok = pcall(function()
            exports["ai-core"]:GetAccountHistory(ref, function(page) p:resolve(page) end, {
                before = query.before, since = query.since, limit = limit,
            })
        end)
        if ok then
            SetTimeout(5000, function() p:resolve(nil) end)
            local page = Citizen.Await(p)
            if type(page) == "table" then return page end
        end
    end

    local ownerType, ownerId, account = Ledger.Resolve(ref)
    if not ownerType or not ensureTable() then return { rows = {} } end

    local sql = "SELECT id, amount, balance, reason, actor, `at` FROM framezero_ledger WHERE owner_type = ? AND owner_id = ? AND account = ?"
    local params = { ownerType, ownerId, account }
    if tonumber(query.before) then sql = sql .. " AND id < ?" params[#params + 1] = tonumber(query.before) end
    if tonumber(query.since) then sql = sql .. " AND `at` >= ?" params[#params + 1] = tonumber(query.since) end
    sql = sql .. " ORDER BY id DESC LIMIT ?"
    params[#params + 1] = limit + 1

    local rows = framezero.DB.Query(sql, params) or {}
    local nextId
    if #rows > limit then
        rows[#rows] = nil
        nextId = rows[#rows].id
    end
    return { rows = rows, next = nextId }
end

-- Limpeza de linhas antigas (Config.Ledger.keepDays, 0 = nunca).
-- Cleanup of old rows (Config.Ledger.keepDays, 0 = never).
CreateThread(function()
    Wait(20000)
    local days = tonumber(Config.Ledger and Config.Ledger.keepDays) or 90
    if not enabled() or days <= 0 or aicoreNative() then return end
    if ensureTable() then
        framezero.DB.Execute("DELETE FROM framezero_ledger WHERE `at` < ?", { os.time() - days * 86400 })
    end
end)
