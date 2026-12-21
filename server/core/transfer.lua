--[[
    FRAMEZERO BRIDGE - TRANSFERÊNCIA E DINHEIRO COMPARTILHADO / TRANSFER & SHARED MONEY

    [PT] Dinheiro compartilhado (job/gang) e transferência segura entre contas, com rollback e ledger.
    [EN] Shared money (job/gang) and safe transfers between accounts, with rollback and ledger.
]]
-- Dinheiro compartilhado (job/gang) e transferência segura entre contas.
-- Shared money (job/gang) and safe transfer between accounts.
--
-- Transfer: no ai-core usa a transação nativa (uma só, com taxa e duas linhas de ledger).
-- Nos demais frameworks não há transação de banco entre providers diferentes, então a bridge faz
-- débito -> crédito com desfazimento (rollback) se o crédito falhar, trava as contas durante a operação
-- e grava o ledger. Se até o rollback falhar, registra um erro crítico no log.
-- Transfer: on ai-core it uses the native transaction (a single one, with fee and two ledger lines).
-- On the other frameworks there is no database transaction across different providers, so the bridge does
-- debit -> credit with rollback if the credit fails, locks the accounts during the operation
-- and writes the ledger. If even the rollback fails, it logs a critical error.

framezero = framezero or {}
framezero.SharedMoney = framezero.SharedMoney or {}
framezero.Transfer = framezero.Transfer or {}

local Shared = framezero.SharedMoney

local function validReason(reason)
    return type(reason) == "string" and framezero.Trim(reason) ~= ""
end

local function aicoreShared()
    return framezero.IsStarted("ai-core") and exports["ai-core"] and exports["ai-core"].GetSharedMoney
end

local function societyKey(kind, id)
    id = tostring(id or "")
    if id == "" then return nil end
    if kind == "gang" then return "gang_" .. id end
    return id
end

function Shared.Get(kind, id, account)
    if kind ~= "job" and kind ~= "gang" then return 0 end
    account = account or "bank"
    if aicoreShared() then
        local ok, v = pcall(function() return exports["ai-core"]:GetSharedMoney(kind, tostring(id), account) end)
        if ok and v ~= nil then return tonumber(v) or 0 end
    end
    if account ~= "bank" then return 0 end
    local key = societyKey(kind, id)
    return key and framezero.Society.GetMoney(key) or 0
end

function Shared.Add(kind, id, amount, reason, account)
    if kind ~= "job" and kind ~= "gang" then return false end
    if not validReason(reason) then
        framezero.Log("warn", "AddSharedMoney recusado: 'reason' é obrigatório.")
        return false
    end
    amount = framezero.PositiveInt(amount)
    if not amount then return false end
    account = account or "bank"
    local ok
    if aicoreShared() then
        local called, res = pcall(function() return exports["ai-core"]:AddSharedMoney(kind, tostring(id), account, amount, reason) == true end)
        ok = called and res
    elseif account == "bank" then
        local key = societyKey(kind, id)
        ok = key and framezero.Society.AddMoney(key, amount, reason) or false
    end
    if ok and not aicoreShared() then
        framezero.Ledger.Record({ owner = kind, id = id, account = account }, amount, Shared.Get(kind, id, account), reason, GetInvokingResource())
    end
    return ok == true
end

function Shared.Remove(kind, id, amount, reason, account)
    if kind ~= "job" and kind ~= "gang" then return false end
    if not validReason(reason) then
        framezero.Log("warn", "RemoveSharedMoney recusado: 'reason' é obrigatório.")
        return false
    end
    amount = framezero.PositiveInt(amount)
    if not amount then return false end
    account = account or "bank"
    local ok
    if aicoreShared() then
        local called, res = pcall(function() return exports["ai-core"]:RemoveSharedMoney(kind, tostring(id), account, amount, reason) == true end)
        ok = called and res
    elseif account == "bank" then
        local key = societyKey(kind, id)
        ok = key and framezero.Society.RemoveMoney(key, amount, reason) or false
    end
    if ok and not aicoreShared() then
        framezero.Ledger.Record({ owner = kind, id = id, account = account }, -amount, Shared.Get(kind, id, account), reason, GetInvokingResource())
    end
    return ok == true
end

-- Pontas da transferência / Transfer endpoints

local function endpoint(ref)
    if type(ref) ~= "table" then return nil end
    local account = tostring(ref.account or "bank")

    if ref.source then
        local src = tonumber(ref.source)
        if not src or GetPlayerName(src) == nil then return nil end
        local fw = framezero.Active.framework
        if not fw then return nil end
        if account == "bank" then
            return {
                key = "p:" .. src .. ":bank",
                get = function() return framezero.Banking.GetBalance(src) end,
                add = function(n, why) return framezero.Banking.AddMoney(src, n, why) == true end,
                remove = function(n, why) return framezero.Banking.RemoveMoney(src, n, why) == true end,
            }
        end
        return {
            key = "p:" .. src .. ":" .. account,
            get = function() return tonumber(fw.getMoney and fw.getMoney(src, account)) or 0 end,
            add = function(n) return fw.addMoney and fw.addMoney(src, n, account) == true end,
            remove = function(n) return fw.removeMoney and fw.removeMoney(src, n, account) == true end,
        }
    end

    if (ref.owner == "job" or ref.owner == "gang") and ref.id ~= nil then
        return {
            key = ref.owner .. ":" .. tostring(ref.id) .. ":" .. account,
            get = function() return Shared.Get(ref.owner, ref.id, account) end,
            add = function(n, why) return Shared.Add(ref.owner, ref.id, n, why, account) end,
            remove = function(n, why) return Shared.Remove(ref.owner, ref.id, n, why, account) end,
            shared = true,
        }
    end
    return nil
end

local locks = {}

local function withLocks(keys, fn)
    table.sort(keys)
    local deadline = GetGameTimer() + 5000
    while true do
        local busy = false
        for _, k in ipairs(keys) do if locks[k] then busy = true break end end
        if not busy then break end
        if GetGameTimer() > deadline then return false, "lock_timeout" end
        Wait(0)
    end
    for _, k in ipairs(keys) do locks[k] = true end
    local ok, res = pcall(fn)
    for _, k in ipairs(keys) do locks[k] = nil end
    if not ok then
        framezero.Log("error", "TransferMoney: %s", tostring(res))
        return false, "error"
    end
    return res
end

-- from/to: referência de conta (ver ledger.lua). Retorna true/false.
-- from/to: account reference (see ledger.lua). Returns true/false.
function framezero.Transfer.Money(from, to, amount, reason, fee)
    if not validReason(reason) then
        framezero.Log("warn", "TransferMoney recusado: 'reason' é obrigatório.")
        return false
    end
    amount = framezero.PositiveInt(amount)
    if not amount then return false end
    fee = math.max(0, math.floor(tonumber(fee) or 0))
    if Config.MaxMoneyPerCall and Config.MaxMoneyPerCall > 0 and amount > Config.MaxMoneyPerCall then
        framezero.Log("warn", "TransferMoney abortado: quantia %s excede Config.MaxMoneyPerCall (%s)", amount, Config.MaxMoneyPerCall)
        return false
    end

    -- ai-core: transação única nativa / ai-core: native single transaction
    if framezero.IsStarted("ai-core") and exports["ai-core"] and exports["ai-core"].TransferMoney then
        -- Se o ai-core falhar no meio, NÃO repete pelo caminho da bridge (poderia mover o dinheiro duas vezes)
        -- If ai-core fails midway, it does NOT retry through the bridge path (it could move the money twice)
        local ok, res = pcall(function() return exports["ai-core"]:TransferMoney(from, to, amount, reason, fee) == true end)
        if not ok then
            framezero.Log("error", "TransferMoney: ai-core falhou (%s). Nada foi repetido; confira as contas.", tostring(res))
            return false
        end
        return res
    end

    local a, b = endpoint(from), endpoint(to)
    if not a or not b or a.key == b.key then return false end
    local total = amount + fee
    local actor = GetInvokingResource()

    local result = withLocks({ a.key, b.key }, function()
        if (tonumber(a.get()) or 0) < total then return false end
        if not a.remove(total, reason) then return false end
        if not b.add(amount, reason) then
            if not a.add(total, "rollback: " .. reason) then
                framezero.Log("error", "TransferMoney: ROLLBACK FALHOU (%s -> %s, %s). Conferir manualmente.", a.key, b.key, total)
                framezero.Ledger.Record(from, 0, nil, "ROLLBACK_FAILED: " .. reason, actor)
            end
            return false
        end
        return true
    end)

    -- contas compartilhadas já gravam o próprio ledger em Shared.Add/Remove / shared accounts already write their own ledger in Shared.Add/Remove
    if result == true then
        if not a.shared then framezero.Ledger.Record(from, -total, a.get(), reason, actor) end
        if not b.shared then framezero.Ledger.Record(to, amount, b.get(), reason, actor) end
        -- A taxa sai da conta de origem e não entra em nenhuma conta: fica registrada à parte
        -- The fee leaves the source account and enters no account: it is recorded separately
        if fee > 0 then framezero.Ledger.Record(from, 0, nil, ("fee %d (retida): %s"):format(fee, reason), actor) end
    end
    return result == true
end
