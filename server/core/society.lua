--[[
    FRAMEZERO BRIDGE - SOCIEDADES / EMPRESAS / SOCIETIES & BUSINESSES

    [PT] Contas de sociedades, empresas e facções (SocietyMoney). Compatível com Renewed-Banking,
         qb-banking, qb-management, esx_addonaccount e vRP/Creative.
    [EN] Society, business and gang accounts (SocietyMoney). Compatible with Renewed-Banking,
         qb-banking, qb-management, esx_addonaccount and vRP/Creative.
]]

framezero = framezero or {}
framezero.Society = framezero.Society or {}

local function cleanJob(society)
    if type(society) ~= "string" then return "" end
    return society:gsub("^society_", "")
end

local function esxShared(name)
    local p, done = promise.new(), false
    local function finish(v)
        if done then return end
        done = true
        p:resolve(v)
    end
    TriggerEvent("esx_addonaccount:getSharedAccount", name, function(acc) finish(acc or false) end)
    SetTimeout(3000, function() finish(false) end)
    return Citizen.Await(p) or nil
end

local BANKS = { "framezero_banking", "ai-core", "Renewed-Banking", "qb-banking", "qbx_management", "qb-management", "okokBanking", "fd_banking", "snipe-banking", "esx_addonaccount" }

-- A tabela society_money só vale quando não há sistema bancário: com um iniciado, a recusa
-- dele é a resposta. A tabela é conferida antes porque consultar uma inexistente pode travar.
-- The society_money table only applies when there is no banking system: with one started, its refusal
-- is the answer. The table is checked first because querying a nonexistent one can hang.
local tableCache, tableCheckedAt = nil, 0
local function useTable()
    for _, bank in ipairs(BANKS) do
        if framezero.IsStarted(bank) then return false end
    end
    -- existência da tabela em cache por 60 s (evita um SHOW TABLES a cada chamada) / table existence cached for 60 s (avoids a SHOW TABLES on every call)
    local now = GetGameTimer()
    if tableCache == nil or now - tableCheckedAt > 60000 then
        tableCache = framezero.DB.TableExists("society_money")
        tableCheckedAt = now
    end
    return tableCache
end

-- Uma retirada por sociedade de cada vez: a checagem de saldo e a retirada não se intercalam
-- One withdrawal per society at a time: the balance check and the withdrawal never interleave
local removing = {}

function framezero.Society.GetMoney(society)
    local job = cleanJob(society)
    if job == "" then return 0 end

    -- 0. framezero_banking & ai-core
    if framezero.IsStarted("framezero_banking") and exports["framezero_banking"].GetSocietyMoney then
        local ok, money = pcall(function() return exports["framezero_banking"]:GetSocietyMoney(job) end)
        if ok and money ~= nil then return tonumber(money) or 0 end
    end

    if framezero.IsStarted("ai-core") and exports["ai-core"].GetSharedMoney then
        local ok, money = pcall(function() return exports["ai-core"]:GetSharedMoney("job", job, "bank") end)
        if ok and money ~= nil then return tonumber(money) or 0 end
    end

    -- 1. Renewed-Banking
    if framezero.IsStarted("Renewed-Banking") and exports["Renewed-Banking"].getAccountMoney then
        local ok, money = pcall(function() return exports["Renewed-Banking"]:getAccountMoney(job) end)
        if ok and money then return tonumber(money) or 0 end
    end

    -- 2. qb-banking / snipe-banking / fd_banking
    if framezero.IsStarted("qb-banking") and exports["qb-banking"].GetAccountBalance then
        local ok, money = pcall(function() return exports["qb-banking"]:GetAccountBalance(job) end)
        if ok and money then return tonumber(money) or 0 end
    end

    if framezero.IsStarted("snipe-banking") and exports["snipe-banking"].GetAccountBalance then
        local ok, money = pcall(function() return exports["snipe-banking"]:GetAccountBalance(job) end)
        if ok and money then return tonumber(money) or 0 end
    end

    if framezero.IsStarted("fd_banking") and exports["fd_banking"].getAccountMoney then
        local ok, money = pcall(function() return exports["fd_banking"]:getAccountMoney(job) end)
        if ok and money then return tonumber(money) or 0 end
    end

    -- 3. qb-management / qbx_management / okokBanking
    if framezero.IsStarted("qbx_management") and exports["qbx_management"].GetAccount then
        local ok, money = pcall(function() return exports["qbx_management"]:GetAccount(job) end)
        if ok and money then return tonumber(money) or 0 end
    end

    if framezero.IsStarted("qb-management") and exports["qb-management"].GetAccount then
        local ok, money = pcall(function() return exports["qb-management"]:GetAccount(job) end)
        if ok and money then return tonumber(money) or 0 end
    end

    if framezero.IsStarted("okokBanking") and exports["okokBanking"].GetAccount then
        local ok, money = pcall(function() return exports["okokBanking"]:GetAccount(job) end)
        if ok and money then return tonumber(money) or 0 end
    end

    -- 4. esx_addonaccount
    if framezero.IsStarted("esx_addonaccount") then
        local acc = esxShared("society_" .. job)
        if acc and acc.money then return tonumber(acc.money) or 0 end
    end

    -- 5. vRP / Creative (consulta banco ou srv_data)
    if useTable() then
        local balance = framezero.DB.Scalar("SELECT money FROM society_money WHERE society = ? LIMIT 1", { job })
        return tonumber(balance) or 0
    end

    return 0
end

function framezero.Society.AddMoney(society, amount, reason)
    amount = framezero.PositiveInt(amount)
    if not amount or amount <= 0 then return false end
    local job = cleanJob(society)
    if job == "" then return false end

    -- 0. framezero_banking & ai-core
    if framezero.IsStarted("framezero_banking") and exports["framezero_banking"].AddSocietyMoney then
        local ok, res = pcall(function() return exports["framezero_banking"]:AddSocietyMoney(job, amount, reason or "FrameZero") == true end)
        if ok and res then return true end
    end

    if framezero.IsStarted("ai-core") and exports["ai-core"].AddSharedMoney then
        local ok, res = pcall(function() return exports["ai-core"]:AddSharedMoney("job", job, "bank", math.floor(amount), reason or "FrameZero") == true end)
        if ok and res then return true end
    end

    -- 1. Renewed-Banking
    if framezero.IsStarted("Renewed-Banking") and exports["Renewed-Banking"].addAccountMoney then
        local ok, res = pcall(function() return exports["Renewed-Banking"]:addAccountMoney(job, amount) ~= false end)
        if ok and res then return true end
    end

    -- 2. qb-banking / snipe-banking / fd_banking
    if framezero.IsStarted("qb-banking") and exports["qb-banking"].AddMoney then
        local ok, res = pcall(function() return exports["qb-banking"]:AddMoney(job, amount, reason or "FrameZero") ~= false end)
        if ok and res then return true end
    end

    if framezero.IsStarted("snipe-banking") and exports["snipe-banking"].AddMoneyToAccount then
        local ok, res = pcall(function() return exports["snipe-banking"]:AddMoneyToAccount(job, amount) ~= false end)
        if ok and res then return true end
    end

    -- 3. qbx_management / qb-management / okokBanking
    if framezero.IsStarted("qbx_management") and exports["qbx_management"].AddMoney then
        local ok, res = pcall(function() return exports["qbx_management"]:AddMoney(job, amount) ~= false end)
        if ok and res then return true end
    end

    if framezero.IsStarted("qb-management") and exports["qb-management"].AddMoney then
        local ok, res = pcall(function() return exports["qb-management"]:AddMoney(job, amount) ~= false end)
        if ok and res then return true end
    end

    if framezero.IsStarted("okokBanking") and exports["okokBanking"].AddMoney then
        local ok, res = pcall(function() return exports["okokBanking"]:AddMoney(job, amount) ~= false end)
        if ok and res then return true end
    end

    -- 4. esx_addonaccount
    if framezero.IsStarted("esx_addonaccount") then
        local acc = esxShared("society_" .. job)
        if acc and acc.addMoney then
            acc.addMoney(amount)
            return true
        end
    end

    -- 5. Fallback vRP / banco (true somente se alguma linha mudou)
    if not useTable() then return false end
    local rows = framezero.DB.Update([[
        INSERT INTO society_money (society, money) VALUES (?, ?)
        ON DUPLICATE KEY UPDATE money = money + VALUES(money)
    ]], { job, amount })
    return (tonumber(rows) or 0) > 0
end

local removeMoney

function framezero.Society.RemoveMoney(society, amount, reason)
    amount = framezero.PositiveInt(amount)
    if not amount or amount <= 0 then return false end
    local job = cleanJob(society)
    if job == "" then return false end

    local deadline = GetGameTimer() + 5000
    while removing[job] do
        if GetGameTimer() > deadline then return false end
        Wait(0)
    end
    removing[job] = true
    local ok, res = pcall(removeMoney, society, job, amount, reason)
    removing[job] = nil
    if not ok then
        framezero.Log("error", "Society.RemoveMoney: %s", tostring(res))
        return false
    end
    return res == true
end

removeMoney = function(society, job, amount, reason)

    -- Verifica saldo prévio para nunca negativar
    -- Checks the previous balance so it never goes negative
    local current = framezero.Society.GetMoney(society)
    if current < amount then return false end

    -- 0. framezero_banking & ai-core
    if framezero.IsStarted("framezero_banking") and exports["framezero_banking"].RemoveSocietyMoney then
        local ok, res = pcall(function() return exports["framezero_banking"]:RemoveSocietyMoney(job, amount, reason or "FrameZero") == true end)
        if ok and res then return true end
    end

    if framezero.IsStarted("ai-core") and exports["ai-core"].RemoveSharedMoney then
        local ok, res = pcall(function() return exports["ai-core"]:RemoveSharedMoney("job", job, "bank", math.floor(amount), reason or "FrameZero") == true end)
        if ok and res then return true end
    end

    -- 1. Renewed-Banking
    if framezero.IsStarted("Renewed-Banking") and exports["Renewed-Banking"].removeAccountMoney then
        local ok, res = pcall(function() return exports["Renewed-Banking"]:removeAccountMoney(job, amount) == true end)
        if ok and res then return true end
    end

    -- 2. qb-banking / snipe-banking
    if framezero.IsStarted("qb-banking") and exports["qb-banking"].RemoveMoney then
        local ok, res = pcall(function() return exports["qb-banking"]:RemoveMoney(job, amount, reason or "FrameZero") == true end)
        if ok and res then return true end
    end

    if framezero.IsStarted("snipe-banking") and exports["snipe-banking"].RemoveMoneyFromAccount then
        local ok, res = pcall(function() return exports["snipe-banking"]:RemoveMoneyFromAccount(job, amount) == true end)
        if ok and res then return true end
    end

    -- 3. qbx_management / qb-management / okokBanking
    if framezero.IsStarted("qbx_management") and exports["qbx_management"].RemoveMoney then
        local ok, res = pcall(function() return exports["qbx_management"]:RemoveMoney(job, amount) == true end)
        if ok and res then return true end
    end

    if framezero.IsStarted("qb-management") and exports["qb-management"].RemoveMoney then
        local ok, res = pcall(function() return exports["qb-management"]:RemoveMoney(job, amount) == true end)
        if ok and res then return true end
    end

    if framezero.IsStarted("okokBanking") and exports["okokBanking"].RemoveMoney then
        local ok, res = pcall(function() return exports["okokBanking"]:RemoveMoney(job, amount) == true end)
        if ok and res then return true end
    end

    -- 4. esx_addonaccount
    if framezero.IsStarted("esx_addonaccount") then
        local acc = esxShared("society_" .. job)
        if acc and acc.removeMoney then
            acc.removeMoney(amount)
            return true
        end
    end

    -- 5. Fallback vRP / banco (true somente se alguma linha mudou)
    if not useTable() then return false end
    local rows = framezero.DB.Update("UPDATE society_money SET money = money - ? WHERE society = ? AND money >= ?", { amount, job, amount })
    return (tonumber(rows) or 0) > 0
end
