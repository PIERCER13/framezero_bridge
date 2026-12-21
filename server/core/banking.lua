--[[
    FRAMEZERO BRIDGE - BANCO PESSOAL / PERSONAL BANKING

    [PT] Adaptador unificado de banco pessoal, com fallback no dinheiro de banco do framework. Suporta
         framezero_banking, wasabi_banking, omes_banking, prism_banking, tgg-banking, okokBanking,
         Renewed-Banking, qb-banking, ps-banking, fd_banking, snipe-banking, esx_banking, pefcl e wow_banking.
    [EN] Unified personal banking adapter, with fallback to the framework bank money. Supports
         framezero_banking, wasabi_banking, omes_banking, prism_banking, tgg-banking, okokBanking,
         Renewed-Banking, qb-banking, ps-banking, fd_banking, snipe-banking, esx_banking, pefcl and wow_banking.
]]

framezero.Banking = framezero.Banking or {}

local PROVIDERS = {
    "framezero_banking",
    "wasabi_banking",
    "omes_banking",
    "prism_banking",
    "pefcl",
    "wow_banking",
    "nn_banking",
    "tgg-banking",
    "okokBanking",
    "Renewed-Banking",
    "qb-banking",
    "ps-banking",
    "fd_banking",
    "snipe-banking",
    "esx_banking",
}

local function safe(fn, fallback)
    local ok, res = pcall(fn)
    if ok and res ~= nil then return res end
    return fallback
end

function framezero.Banking.Detect()
    for _, name in ipairs(PROVIDERS) do
        if framezero.IsStarted(name) then return name end
    end
    return nil
end

-- A bridge só lê o saldo dos provedores nos quais também sabe gravar (WRITABLE).
-- Os demais (okokBanking, Renewed, qb-banking...) usam o dinheiro de banco do próprio framework,
-- que é onde eles guardam o saldo pessoal. Assim leitura e gravação nunca apontam para contas diferentes.
-- The bridge only reads the balance from providers it can also write to (WRITABLE).
-- The others (okokBanking, Renewed, qb-banking...) use the framework's own bank money,
-- which is where they keep the personal balance. This way reading and writing never point to different accounts.
local WRITABLE = { framezero_banking = true, wasabi_banking = true, omes_banking = true, prism_banking = true, pefcl = true, wow_banking = true, nn_banking = true }

local function overLimit(amount)
    return Config.MaxMoneyPerCall and Config.MaxMoneyPerCall > 0 and amount > Config.MaxMoneyPerCall
end

function framezero.Banking.GetBalance(src)
    src = tonumber(src) or src
    local provider = framezero.Banking.Detect()
    if not WRITABLE[provider] then return framezero.API.GetMoney(src, "bank") end
    local cid = framezero.API.GetPlayerId(src)

    if provider == "framezero_banking" then
        local bal = safe(function() return exports["framezero_banking"]:GetBankBalance(src) end, nil)
        if type(bal) == "number" then return bal end
    elseif provider == "wasabi_banking" and cid then
        local bal = safe(function() return exports["wasabi_banking"]:GetAccountBalance(cid, "bank") end, nil)
        if type(bal) == "number" then return bal end
    elseif provider == "omes_banking" then
        local bal = safe(function() return exports["omes_banking"]:GetBankBalance(src) end, nil)
        if type(bal) == "number" then return bal end
    elseif provider == "pefcl" then
        local bal = safe(function() return exports["pefcl"]:getDefaultAccountBalance(src) end, nil)
        if type(bal) == "number" then return bal end
    elseif provider == "wow_banking" and cid then
        local bal = safe(function() return exports["wow_banking"]:GetAccountBalance(cid) end, nil)
        if type(bal) == "number" then return bal end
    elseif provider == "nn_banking" then
        -- GetBalance(source, seletorDeConta): sem seletor usa a conta padrão / GetBalance(source, accountSelector): no selector uses the default account
        local bal = safe(function() return exports["nn_banking"]:GetBalance(src) end, nil)
        if type(bal) == "number" then return bal end
    elseif provider == "prism_banking" then
        local accs = safe(function() return exports["prism_banking"]:GetBankAccounts(src) end, nil)
        if type(accs) == "table" and accs[1] and type(accs[1].balance) == "number" then
            return accs[1].balance
        end
    end

    return framezero.API.GetMoney(src, "bank")
end

function framezero.Banking.AddMoney(src, amount, reason)
    src = tonumber(src) or src
    amount = framezero.PositiveInt(amount)
    if not amount or amount <= 0 or overLimit(amount) then return false end

    local provider = framezero.Banking.Detect()
    local cid = framezero.API.GetPlayerId(src)
    local desc = tostring(reason or "FrameZero")

    if provider == "framezero_banking" then
        if safe(function() return exports["framezero_banking"]:AddMoney(src, amount, desc, "bank") == true end, false) then
            return true
        end
    elseif provider == "wasabi_banking" and cid then
        if safe(function() return exports["wasabi_banking"]:AddMoney("bank", cid, amount, src) == true end, false) then
            pcall(function() exports["wasabi_banking"]:Transaction(cid, desc, amount, "deposit", "personal") end)
            return true
        end
    elseif provider == "omes_banking" then
        if safe(function() exports["omes_banking"]:AddBankMoney(src, amount, desc) return true end, false) then
            return true
        end
    elseif provider == "pefcl" then
        -- Os exports do PEFCL não documentam retorno: confirma pela diferença de saldo / The PEFCL exports document no return value: confirms through the balance difference
        local before = framezero.Banking.GetBalance(src)
        local ok = pcall(function() exports["pefcl"]:addBankBalance(src, { amount = amount, message = desc }) end)
        if ok and framezero.Banking.GetBalance(src) >= before + amount then return true end
    elseif provider == "nn_banking" then
        -- AddMoney(source, amount, reason, accountSelector) devolve success, saldo|erro / returns success, balance|error
        local before = framezero.Banking.GetBalance(src)
        local ok, res = pcall(function() return exports["nn_banking"]:AddMoney(src, amount, desc) end)
        if ok and res == true then return true end
        if ok and res == nil and framezero.Banking.GetBalance(src) >= before + amount then return true end
    elseif provider == "wow_banking" and cid then
        -- Sem retorno documentado: confirma pela diferença de saldo / No documented return value: confirms through the balance difference
        local before = framezero.Banking.GetBalance(src)
        local ok = pcall(function() exports["wow_banking"]:AddMoney(cid, amount) end)
        if ok and framezero.Banking.GetBalance(src) >= before + amount then return true end
    elseif provider == "prism_banking" then
        if safe(function() exports["prism_banking"]:AddBankingTransaction(src, "deposit", amount, "phone", false, desc, desc) return true end, false) then
            return true
        end
    end

    if WRITABLE[provider] then return false end
    return framezero.API.AddMoney(src, amount, "bank")
end

function framezero.Banking.RemoveMoney(src, amount, reason)
    src = tonumber(src) or src
    amount = framezero.PositiveInt(amount)
    if not amount or amount <= 0 or overLimit(amount) then return false end
    if framezero.Banking.GetBalance(src) < amount then return false end

    local provider = framezero.Banking.Detect()
    local cid = framezero.API.GetPlayerId(src)
    local desc = tostring(reason or "FrameZero")

    if provider == "framezero_banking" then
        if safe(function() return exports["framezero_banking"]:RemoveMoney(src, amount, desc, "bank") == true end, false) then
            return true
        end
    elseif provider == "wasabi_banking" and cid then
        if safe(function() return exports["wasabi_banking"]:RemoveMoney("bank", cid, amount, src) == true end, false) then
            pcall(function() exports["wasabi_banking"]:Transaction(cid, desc, amount, "sent", "personal") end)
            return true
        end
    elseif provider == "omes_banking" then
        if safe(function() exports["omes_banking"]:RemoveBankMoney(src, amount, desc) return true end, false) then
            return true
        end
    elseif provider == "pefcl" then
        local before = framezero.Banking.GetBalance(src)
        local ok = pcall(function() exports["pefcl"]:removeBankBalance(src, { amount = amount, message = desc }) end)
        if ok and framezero.Banking.GetBalance(src) <= before - amount then return true end
    elseif provider == "nn_banking" then
        local before = framezero.Banking.GetBalance(src)
        local ok, res = pcall(function() return exports["nn_banking"]:RemoveMoney(src, amount, desc) end)
        if ok and res == true then return true end
        if ok and res == nil and framezero.Banking.GetBalance(src) <= before - amount then return true end
    elseif provider == "wow_banking" and cid then
        local before = framezero.Banking.GetBalance(src)
        local ok = pcall(function() exports["wow_banking"]:RemoveMoney(cid, amount) end)
        if ok and framezero.Banking.GetBalance(src) <= before - amount then return true end
    elseif provider == "prism_banking" then
        if safe(function() exports["prism_banking"]:AddBankingTransaction(src, "withdraw", amount, "phone", false, desc, desc) return true end, false) then
            return true
        end
    end

    if WRITABLE[provider] then return false end
    return framezero.API.RemoveMoney(src, amount, "bank")
end

function framezero.Banking.LogTransaction(src, label, amount, isCredit)
    src = tonumber(src) or src
    local provider = framezero.Banking.Detect()
    local cid = framezero.API.GetPlayerId(src)
    if provider == "esx_banking" then
        pcall(function() exports["esx_banking"]:logTransaction(src, label, isCredit and "DEPOSIT" or "WITHDRAW", amount) end)
    elseif provider == "qb-banking" and cid then
        pcall(function() exports["qb-banking"]:CreateBankStatement(src, cid, amount, label, isCredit and "deposit" or "withdraw", "player") end)
    elseif provider == "okokBanking" and cid then
        pcall(function() exports["okokBanking"]:AddTransaction(cid, { type = isCredit and "deposit" or "withdraw", amount = amount, reason = label }, src) end)
    elseif provider == "omes_banking" then
        pcall(function() exports["omes_banking"]:LogCustomTransaction(src, isCredit and "deposit" or "withdraw", amount, label) end)
    end
end
