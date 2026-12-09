-- Adaptador unificado de Banking pessoal multi-resource (com fallback no dinheiro de banco do framework).
-- Suporta: framezero_banking, wasabi_banking, omes_banking, prism_banking, tgg-banking,
--          okokBanking, Renewed-Banking, qb-banking, ps-banking, fd_banking, snipe-banking, esx_banking.

framezero.Banking = framezero.Banking or {}

local PROVIDERS = {
    "framezero_banking",
    "wasabi_banking",
    "omes_banking",
    "prism_banking",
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

function framezero.Banking.GetBalance(src)
    src = tonumber(src) or src
    local provider = framezero.Banking.Detect()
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
    elseif provider == "prism_banking" then
        local accs = safe(function() return exports["prism_banking"]:GetBankAccounts(src) end, nil)
        if type(accs) == "table" and accs[1] and type(accs[1].balance) == "number" then
            return accs[1].balance
        end
    elseif provider == "tgg-banking" and cid then
        local accs = safe(function() return exports["tgg-banking"]:GetPlayerBankAccounts(cid) end, nil)
        if type(accs) == "table" and accs[1] and type(accs[1].balance) == "number" then
            return accs[1].balance
        end
    elseif provider == "okokBanking" and cid then
        local bal = safe(function() return exports["okokBanking"]:GetAccount(cid) end, nil)
        if type(bal) == "number" then return bal end
    elseif provider == "Renewed-Banking" and cid then
        local bal = safe(function() return exports["Renewed-Banking"]:getAccountMoney(cid) end, nil)
        if type(bal) == "number" then return bal end
    elseif provider == "qb-banking" then
        local bal = safe(function() return exports["qb-banking"]:GetAccountBalance("bank", src) end, nil)
        if type(bal) == "number" then return bal end
    elseif provider == "fd_banking" and cid then
        local acc = safe(function() return exports["fd_banking"]:getPersonalAccount(cid) end, nil)
        if type(acc) == "table" and type(acc.balance) == "number" then return acc.balance end
    elseif provider == "snipe-banking" and cid then
        local bal = safe(function() return exports["snipe-banking"]:GetAccountBalance(cid) end, nil)
        if type(bal) == "number" then return bal end
    elseif provider == "ps-banking" and cid then
        local bal = safe(function() return exports["ps-banking"]:GetAccountBalance(cid) end, nil)
        if type(bal) == "number" then return bal end
    end

    return framezero.API.GetMoney(src, "bank")
end

function framezero.Banking.AddMoney(src, amount, reason)
    src = tonumber(src) or src
    amount = framezero.PositiveInt(amount)
    if not amount or amount <= 0 then return false end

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
    elseif provider == "prism_banking" then
        if safe(function() exports["prism_banking"]:AddBankingTransaction(src, "deposit", amount, "phone", false, desc, desc) return true end, false) then
            return true
        end
    end

    return framezero.API.AddMoney(src, amount, "bank")
end

function framezero.Banking.RemoveMoney(src, amount, reason)
    src = tonumber(src) or src
    amount = framezero.PositiveInt(amount)
    if not amount or amount <= 0 then return false end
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
    elseif provider == "prism_banking" then
        if safe(function() exports["prism_banking"]:AddBankingTransaction(src, "withdraw", amount, "phone", false, desc, desc) return true end, false) then
            return true
        end
    end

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
