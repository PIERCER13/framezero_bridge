--[[
    FRAMEZERO BRIDGE - FRAMEWORK AI-CORE / AI-CORE FRAMEWORK

    [PT] Camada de compatibilidade sobre o Qbox com character cache e layer próprio.
    [EN] Compatibility layer over Qbox with its own character cache and layer.
]]
local function core()
    return exports["ai-core"]
end

local function character(src)
    local ok, c = pcall(function() return core():GetCharacter(tonumber(src) or src) end)
    return ok and type(c) == "table" and c or nil
end

local function qbPlayer(src)
    if not framezero.IsStarted("qb-core") then return nil end
    local ok, p = pcall(function() return exports["qb-core"]:GetCoreObject().Functions.GetPlayer(tonumber(src) or src) end)
    return ok and p or nil
end

framezero.RegisterAdapter("framework", "aicore", {
    priority = 42,

    detect = function()
        return framezero.IsStarted("ai-core")
    end,

    init = function()
        AddEventHandler("QBCore:Server:PlayerLoaded", function(p)
            if p and p.PlayerData and p.PlayerData.source then
                framezero.Internal.PlayerLoaded(p.PlayerData.source)
            end
        end)
        AddEventHandler("QBCore:Server:OnPlayerUnload", function(src)
            framezero.Internal.PlayerUnloaded(src)
        end)
        return true
    end,

    getId = function(src)
        local c = character(src)
        if c and c.citizenid then return tostring(c.citizenid) end
        local p = qbPlayer(src)
        return p and p.PlayerData and p.PlayerData.citizenid and tostring(p.PlayerData.citizenid) or nil
    end,

    getSource = function(id)
        local ok, s = pcall(function() return core():GetSourceByCitizenId(tostring(id)) end)
        if ok and s then return s end
        local numId = tonumber(id)
        if numId then
            local ok2, s2 = pcall(function() return core():GetSourceByCharId(numId) end)
            if ok2 and s2 then return s2 end
        end
        return nil
    end,

    getPlayers = function()
        local list = {}
        local ok, sources = pcall(function() return core():GetLoadedSources() end)
        if ok and type(sources) == "table" then
            for _, src in pairs(sources) do
                if type(src) == "number" then list[#list + 1] = src end
            end
        end
        return list
    end,

    getName = function(src)
        local c = character(src)
        if c and (c.firstname or c.lastname) then
            return framezero.Trim((c.firstname or "") .. " " .. (c.lastname or ""))
        end
        local p = qbPlayer(src)
        if p and p.PlayerData and p.PlayerData.charinfo then
            local ci = p.PlayerData.charinfo
            return framezero.Trim((ci.firstname or "") .. " " .. (ci.lastname or ""))
        end
        return GetPlayerName(src)
    end,

    hasPermission = function(src, permission)
        if IsPlayerAceAllowed(src, permission) then return true end
        local ok, has = pcall(function() return core():HasGroup(src, permission) == true end)
        return ok and has == true
    end,

    getJob = function(src)
        local ok, job = pcall(function() return core():GetCurrentJob(src) end)
        if ok and type(job) == "table" and (job.job or job.name) then
            local dutyOk, duty = pcall(function() return core():GetDutyJob(src) end)
            return {
                name = job.job or job.name,
                label = job.label or job.job or job.name,
                grade = tonumber(job.grade) or 0,
                gradeLabel = job.gradeName or job.gradeLabel,
                onDuty = (dutyOk and duty ~= nil and duty == (job.job or job.name)) or job.onduty == true,
            }
        end
        local p = qbPlayer(src)
        local pj = p and p.PlayerData and p.PlayerData.job
        if not pj then return nil end
        return {
            name = pj.name,
            label = pj.label,
            grade = pj.grade and pj.grade.level or 0,
            gradeLabel = pj.grade and pj.grade.name,
            onDuty = pj.onduty ~= false,
        }
    end,

    getGang = function(src)
        local ok, gang = pcall(function() return core().GetGang and core():GetGang(src) end)
        if ok and type(gang) == "table" and (gang.name or gang.gang) then
            return {
                name = gang.gang or gang.name,
                label = gang.label or gang.gang or gang.name,
                grade = tonumber(gang.grade) or 0,
                gradeLabel = gang.gradeName or gang.gradeLabel,
            }
        end
        local p = qbPlayer(src)
        local pg = p and p.PlayerData and p.PlayerData.gang
        if not pg then return nil end
        return {
            name = pg.name,
            label = pg.label,
            grade = pg.grade and pg.grade.level or 0,
            gradeLabel = pg.grade and pg.grade.name,
        }
    end,

    getMoney = function(src, acc)
        local key = acc == "bank" and "bank" or (acc == "black_money" and "black_money" or "cash")
        local ok, bal = pcall(function() return core():GetMoney(src, key) end)
        return ok and (tonumber(bal) or 0) or 0
    end,

    addMoney = function(src, amount, acc)
        local key = acc == "bank" and "bank" or (acc == "black_money" and "black_money" or "cash")
        local ok, res = pcall(function() return core():AddMoney(src, key, math.floor(amount), "framezero_bridge") end)
        return ok and res == true
    end,

    removeMoney = function(src, amount, acc)
        local key = acc == "bank" and "bank" or (acc == "black_money" and "black_money" or "cash")
        local ok, bal = pcall(function() return core():GetMoney(src, key) end)
        if not ok or (tonumber(bal) or 0) < amount then return false end
        local ok2, res = pcall(function() return core():RemoveMoney(src, key, math.floor(amount), "framezero_bridge") end)
        return ok2 and res == true
    end,

    getItemCount = function(src, item)
        local ok, count = pcall(function() return core():GetItemCount(src, item) end)
        return ok and (tonumber(count) or 0) or 0
    end,

    canCarry = function(src, item, amount)
        local ok, can = pcall(function()
            if core().CanCarryItem then return core():CanCarryItem(src, item, amount) == true end
            return true
        end)
        return not ok or can == true
    end,

    addItem = function(src, item, amount, metadata)
        local ok, res = pcall(function() return core():AddItem(src, item, amount, metadata) == true end)
        return ok and res == true
    end,

    removeItem = function(src, item, amount)
        local ok, res = pcall(function() return core():RemoveItem(src, item, amount) == true end)
        return ok and res == true
    end,

    getInventory = function(src)
        local ok, items = pcall(function() return core():GetItems(src) end)
        if not ok or type(items) ~= "table" then return {} end
        local list = {}
        for _, it in pairs(items) do
            if type(it) == "table" and it.name then
                list[#list + 1] = {
                    name = it.name,
                    label = it.label or it.name,
                    amount = tonumber(it.count or it.amount) or 1,
                    slot = it.slot,
                    metadata = it.metadata or it.info,
                }
            end
        end
        return list
    end,

    notify = function(src, kind, message, duration)
        if framezero.IsStarted("qbx_core") and exports.qbx_core.Notify then
            pcall(function() exports.qbx_core:Notify(src, message, kind, duration) end)
            return
        end
        TriggerClientEvent("QBCore:Notify", src, message, kind == "info" and "primary" or kind, duration)
    end,

    revive = function(src)
        TriggerClientEvent("hospital:client:Revive", src)
    end,

    -- Multi-job: todos os jobs do personagem (o atual primeiro)
    -- Multi-job: all of the character's jobs (the current one first)
    getJobs = function(src)
        local ok, jobs = pcall(function() return core():GetJobs(src) end)
        if not ok or type(jobs) ~= "table" then return nil end
        local current = framezero.SafeCall(function() return core():GetCurrentJob(src) end, nil)
        local dutyJob = framezero.SafeCall(function() return core():GetDutyJob(src) end, nil)
        local list = {}
        for _, j in ipairs(jobs) do
            local name = j.job or j.name
            if name then
                local entry = {
                    name = name,
                    label = j.label or name,
                    grade = tonumber(j.grade) or 0,
                    gradeLabel = j.gradeName or j.gradeLabel,
                    onDuty = dutyJob == name,
                }
                if current and (current.job or current.name) == name then
                    table.insert(list, 1, entry)
                else
                    list[#list + 1] = entry
                end
            end
        end
        return list
    end,

    onDutyCount = function(job)
        local ok, n = pcall(function() return core():GetOnDutyCount(job) end)
        return ok and tonumber(n) or nil
    end,

    -- Inventário em lote / salvar / limpar (o inventário ativo do ai-core responde)
    canCarryItems = function(src, items)
        local ok, res = pcall(function() return core():CanCarryItems(src, items) end)
        if ok and res ~= nil then return res == true end
        return nil
    end,

    saveInventory = function(src, cb)
        core():SaveInventory(src, cb)
    end,

    setMaxWeight = function(src, grams)
        local ok, res = pcall(function() return core():SetMaxWeight(src, grams) end)
        return ok and res == true
    end,

    clearInventory = function(src)
        local ok, res = pcall(function() return core():ClearInventory(src) end)
        return ok and res == true
    end,

    setMetadata = function(src, slot, metadata)
        local ok, res = pcall(function() return core():SetItemMetadata(src, slot, metadata) end)
        return ok and res == true
    end,
})
