--[[
    FRAMEZERO BRIDGE - API DO SERVIDOR / SERVER API

    [PT] API pública do servidor, detecção de adaptadores e comandos. Toda função pode ser trocada em
         custom/server.lua.
    [EN] Public server API, adapter detection and commands. Every function can be overridden in
         custom/server.lua.
]]
local API = {}
framezero.Internal = { loaded = {}, unloaded = {} }

local function framework() return framezero.Active.framework end

local function isOnline(src)
    src = tonumber(src)
    return src ~= nil and GetPlayerName(src) ~= nil
end

local function dirtyMoney()
    return Config.DirtyMoney[framework().name] or {}
end

local function isAllowedResource()
    if not Config.AllowedResources or #Config.AllowedResources == 0 then return true end
    local invoker = GetInvokingResource()
    if not invoker or invoker == framezero.Resource then return true end
    for _, res in ipairs(Config.AllowedResources) do
        if res == invoker then return true end
    end
    framezero.Log("warn", "Acesso bloqueado: resource '%s' não está em Config.AllowedResources.", invoker)
    return false
end

framezero.IsAllowedResource = isAllowedResource

-- Alvo = source online OU id do personagem. Online sem personagem carregado => nil
-- (nunca usa o número do source como id de personagem).
-- Target = online source OR character id. Online without a loaded character => nil
-- (never uses the source number as a character id).
local function resolveCharId(target)
    if target == nil then return nil end
    if isOnline(target) then return API.GetPlayerId(target) end
    return tostring(target)
end

local function runCallbacks(list, label, ...)
    local dead
    for i = 1, #list do
        local ok, err = pcall(list[i].cb, ...)
        if not ok then
            local msg = tostring(err)
            if msg:find("script host failed", 1, true) or msg:find("function reference", 1, true) then
                dead = dead or {}
                dead[#dead + 1] = i
                framezero.Log("warn", "%s: callback de '%s' removido (o resource parou ou reiniciou).", label, list[i].res or "?")
            else
                framezero.Log("error", "%s: %s", label, msg)
            end
        end
    end
    if dead then for j = #dead, 1, -1 do table.remove(list, dead[j]) end end
end

function framezero.Internal.PlayerLoaded(src)
    runCallbacks(framezero.Internal.loaded, "OnPlayerLoaded", src, API.GetPlayerId(src))
end

function framezero.Internal.PlayerUnloaded(src)
    runCallbacks(framezero.Internal.unloaded, "OnPlayerUnloaded", src)
end

function API.OnPlayerLoaded(cb)   framezero.Internal.loaded[#framezero.Internal.loaded + 1]     = { cb = cb, res = GetInvokingResource() } end
function API.OnPlayerUnloaded(cb) framezero.Internal.unloaded[#framezero.Internal.unloaded + 1] = { cb = cb, res = GetInvokingResource() } end

AddEventHandler("onResourceStop", function(res)
    if res == framezero.Resource then return end
    for _, list in ipairs({ framezero.Internal.loaded, framezero.Internal.unloaded }) do
        for i = #list, 1, -1 do
            if list[i].res == res then table.remove(list, i) end
        end
    end
end)

function API.GetPlayerId(src)
    if not isOnline(src) then return nil end
    local id = framezero.Call("framework", "getId", tonumber(src))
    return id and tostring(id) or nil
end

function API.GetSource(id)
    if id == nil then return nil end
    return framezero.Call("framework", "getSource", id)
end
API.GetPlayerByIdentifier = API.GetSource

function API.GetPlayers()
    return framezero.Call("framework", "getPlayers") or {}
end

function API.GetName(src)
    if not isOnline(src) then return nil end
    return framezero.Call("framework", "getName", tonumber(src)) or GetPlayerName(src)
end
API.GetPlayerName = API.GetName

function API.HasPermission(src, permission)
    if not isOnline(src) or type(permission) ~= "string" then return false end
    return framezero.Call("framework", "hasPermission", tonumber(src), permission) == true
end

function API.GetJob(src)
    if not isOnline(src) then return nil end
    return framezero.Call("framework", "getJob", tonumber(src))
end

function API.GetGang(src)
    if not isOnline(src) then return nil end
    return framezero.Call("framework", "getGang", tonumber(src))
end

function API.HasGang(src, gangName, minGrade)
    if not isOnline(src) or not gangName then return false end
    local gang = API.GetGang(src)
    if gang and gang.name == gangName then
        return (tonumber(gang.grade) or 0) >= (tonumber(minGrade) or 0)
    end
    return false
end

function API.SetDuty(src, onDuty)
    if not isAllowedResource() then return false end
    if not isOnline(src) then return false end
    local duty = onDuty == true
    local ps = Player(tonumber(src))
    if ps and ps.state then
        pcall(function() ps.state:set("duty", duty, true) end)
    end
    local fw = framework() and framework().name
    if fw == "aicore" then
        local job = API.GetJob(src)
        local jobName = duty and (job and job.name) or nil
        local ok, res = pcall(function() return exports["ai-core"]:SetDuty(tonumber(src), jobName) ~= false end)
        return ok and res == true
    elseif fw == "qbcore" or fw == "qbox" then
        local QB = exports["qb-core"]:GetCoreObject()
        local p = QB and QB.Functions and QB.Functions.GetPlayer(tonumber(src))
        if p and p.Functions and p.Functions.SetJobDuty then
            p.Functions.SetJobDuty(duty)
            return true
        end
    elseif fw == "esx" then
        local ESX = exports["es_extended"]:getSharedObject()
        local xPlayer = ESX and ESX.GetPlayerFromId and ESX.GetPlayerFromId(tonumber(src))
        if xPlayer and xPlayer.setJobDuty then
            xPlayer.setJobDuty(duty)
            return true
        end
    elseif fw == "oxcore" then
        local ok, p = pcall(function() return exports.ox_core:GetPlayer(tonumber(src)) end)
        if ok and p and p.set then
            p.set("inService", duty)
            return true
        end
    elseif fw == "vrp" or fw == "ndcore" or fw == "tnet" then
        return true
    end
    return false
end

-- Chefia no vRP: só grupos listados em Config.Vrp.BossGroups (nome exato, sem adivinhar por pedaço do nome)
-- Boss in vRP: only groups listed in Config.Vrp.BossGroups (exact name, no guessing by part of the name)
local function vrpBossGroup(name)
    local low = tostring(name or ""):lower()
    for _, g in ipairs(Config.Vrp.BossGroups or {}) do
        if tostring(g):lower() == low then return true end
    end
    return false
end

function API.IsBoss(src, jobName)
    if not isOnline(src) then return false end
    src = tonumber(src)
    local cur = API.GetJob(src)
    local wantJob = jobName or (cur and cur.name)
    if not wantJob or not cur or cur.name ~= wantJob then return false end
    if cur.isboss == true then return true end

    local fw = framework() and framework().name
    if fw == "esx" then
        local ESX = exports["es_extended"]:getSharedObject()
        local xPlayer = ESX and ESX.GetPlayerFromId and ESX.GetPlayerFromId(src)
        local j = xPlayer and xPlayer.job
        if j and j.name == wantJob then
            if j.grade_name == "boss" then return true end
            local def = (ESX.GetJobs and ESX.GetJobs() or ESX.Jobs or {})[wantJob]
            if def and def.grades then
                local maxG = -1
                for k in pairs(def.grades) do maxG = math.max(maxG, tonumber(k) or 0) end
                if maxG >= 0 and (tonumber(j.grade) or 0) >= maxG then return true end
            end
        end
        return false
    elseif fw == "vrp" then
        for _, perm in ipairs({ "boss.permissao", wantJob .. ".boss", "chefe.permissao", "lider.permissao", "admin.permissao" }) do
            if API.HasPermission(src, perm) then return true end
        end
        return vrpBossGroup(wantJob)
    elseif fw == "oxcore" then
        local rows = framezero.DB.TableExists("ox_group_grades")
            and framezero.DB.Scalar("SELECT MAX(grade) FROM `ox_group_grades` WHERE `group` = ?", { wantJob })
        local maxG = tonumber(rows) or 0
        return maxG > 0 and (tonumber(cur.grade) or 0) >= maxG
    elseif fw == "ndcore" then
        local ok, p = pcall(function() return exports.ND_Core:getPlayer(src) end)
        local g = ok and p and p.groups and p.groups[wantJob]
        return type(g) == "table" and g.isBoss == true
    end
    return false
end

function API.GetJobDefinition(jobName)
    if type(jobName) ~= "string" or jobName == "" then return nil end
    local fw = framework() and framework().name
    if fw == "qbox" then
        local ok, def = pcall(function() return exports.qbx_core:GetJob(jobName) end)
        if not ok or not def then return nil end
        local grades = {}
        for k, g in pairs(def.grades or {}) do
            local n = tonumber(k)
            if n then grades[n] = { name = g.name or tostring(n), isboss = g.isboss == true } end
        end
        return { name = jobName, label = def.label or jobName, grades = grades }
    elseif fw == "qbcore" then
        local QB = exports["qb-core"]:GetCoreObject()
        local def = QB and QB.Shared and QB.Shared.Jobs and QB.Shared.Jobs[jobName]
        if not def then return nil end
        local grades = {}
        for k, g in pairs(def.grades or {}) do
            local n = tonumber(k)
            if n then grades[n] = { name = g.name or tostring(n), isboss = g.isboss == true } end
        end
        return { name = jobName, label = def.label or jobName, grades = grades }
    elseif fw == "esx" then
        local ESX = exports["es_extended"]:getSharedObject()
        local def = ESX and ((ESX.GetJobs and ESX.GetJobs() or ESX.Jobs or {})[jobName])
        if not def then return nil end
        local grades, maxG = {}, -1
        for k in pairs(def.grades or {}) do maxG = math.max(maxG, tonumber(k) or 0) end
        for k, g in pairs(def.grades or {}) do
            local n = tonumber(k)
            if n then
                grades[n] = { name = g.label or g.name or tostring(n), isboss = (g.name == "boss" or (maxG >= 0 and n == maxG)) }
            end
        end
        return { name = jobName, label = def.label or jobName, grades = grades }
    elseif fw == "oxcore" and framezero.DB.TableExists("ox_groups") then
        local gRow = framezero.DB.Single("SELECT name, label FROM `ox_groups` WHERE `name` = ? LIMIT 1", { jobName })
        if not gRow then return nil end
        local gRows = framezero.DB.TableExists("ox_group_grades")
            and framezero.DB.Query("SELECT grade, label FROM `ox_group_grades` WHERE `group` = ?", { jobName }) or {}
        local grades, maxG = {}, 0
        for _, gr in ipairs(gRows) do maxG = math.max(maxG, tonumber(gr.grade) or 0) end
        for _, gr in ipairs(gRows) do
            local n = tonumber(gr.grade) or 1
            grades[n] = { name = gr.label or tostring(n), isboss = (maxG > 0 and n == maxG) }
        end
        if not next(grades) then grades[1] = { name = gRow.label or jobName, isboss = false } end
        return { name = jobName, label = gRow.label or jobName, grades = grades }
    elseif fw == "vrp" then
        local label = jobName
        local isBossGrp = vrpBossGroup(jobName)
        return { name = jobName, label = label, grades = { [1] = { name = label, isboss = isBossGrp } } }
    end
    return { name = jobName, label = jobName, grades = { [0] = { name = jobName, isboss = false } } }
end

function API.GetAllJobs()
    local fw = framework() and framework().name
    local out = {}
    if fw == "qbox" or fw == "qbcore" then
        local all
        if fw == "qbox" then
            local ok, res = pcall(function() return exports.qbx_core:GetJobs() end)
            all = ok and res or {}
        else
            local QB = exports["qb-core"]:GetCoreObject()
            all = (QB and QB.Shared and QB.Shared.Jobs) or {}
        end
        for name, def in pairs(all or {}) do
            local boss = false
            for _, g in pairs(def.grades or {}) do if g.isboss == true then boss = true break end end
            out[#out + 1] = { name = name, label = def.label or name, boss = boss }
        end
    elseif fw == "esx" then
        local ESX = exports["es_extended"]:getSharedObject()
        local all = (ESX and ((ESX.GetJobs and ESX.GetJobs()) or ESX.Jobs)) or {}
        for name, def in pairs(all) do
            out[#out + 1] = { name = name, label = def.label or name, boss = name ~= "unemployed" }
        end
    elseif fw == "oxcore" and framezero.DB.TableExists("ox_groups") then
        for _, r in ipairs(framezero.DB.Query("SELECT name, label, type FROM `ox_groups`", {}) or {}) do
            if not r.type or r.type == "job" then
                out[#out + 1] = { name = r.name, label = r.label or r.name, boss = true }
            end
        end
    else
        local seen = {}
        for _, sid in ipairs(API.GetPlayers()) do
            local j = API.GetJob(sid)
            if j and j.name and not seen[j.name] then
                seen[j.name] = true
                out[#out + 1] = { name = j.name, label = j.label or j.name, boss = true }
            end
        end
    end
    table.sort(out, function(a, b) return tostring(a.label):lower() < tostring(b.label):lower() end)
    return out
end

function API.GetJobMembers(jobName)
    if type(jobName) ~= "string" or jobName == "" then return {} end
    local fw = framework() and framework().name
    local out = {}
    if fw == "qbox" then
        local ok, members = pcall(function() return exports.qbx_core:GetGroupMembers(jobName, "job") end)
        for _, m in ipairs((ok and members) or {}) do
            local onSrc = API.GetSource(m.citizenid)
            local p = exports.qbx_core:GetPlayerByCitizenId(m.citizenid) or exports.qbx_core:GetOfflinePlayer(m.citizenid)
            local info = p and p.PlayerData and p.PlayerData.charinfo
            if type(info) == "string" then info = framezero.DecodeJson(info) end
            local full = (type(info) == "table") and framezero.Trim((info.firstname or "") .. " " .. (info.lastname or "")) or m.citizenid
            out[#out + 1] = {
                cid = tostring(m.citizenid),
                name = full ~= "" and full or tostring(m.citizenid),
                grade = tonumber(m.grade) or 0,
                online = onSrc ~= nil,
                onDuty = p ~= nil and onSrc ~= nil and p.PlayerData.job and p.PlayerData.job.name == jobName and p.PlayerData.job.onduty == true,
            }
        end
    elseif fw == "qbcore" then
        local seen = {}
        for _, sid in ipairs(API.GetPlayers()) do
            local j = API.GetJob(sid)
            if j and j.name == jobName then
                local cid = API.GetPlayerId(sid)
                if cid then
                    seen[cid] = true
                    out[#out + 1] = { cid = cid, name = API.GetName(sid) or cid, grade = tonumber(j.grade) or 0, online = true, onDuty = j.onDuty == true }
                end
            end
        end
        if framezero.DB.TableExists("players") then
            for _, r in ipairs(framezero.DB.Query("SELECT citizenid, charinfo, job FROM `players` WHERE JSON_UNQUOTE(JSON_EXTRACT(job, '$.name')) = ?", { jobName }) or {}) do
                if not seen[r.citizenid] then
                    local j = framezero.DecodeJson(r.job) or {}
                    local info = framezero.DecodeJson(r.charinfo) or {}
                    out[#out + 1] = {
                        cid = tostring(r.citizenid),
                        name = framezero.Trim((info.firstname or "?") .. " " .. (info.lastname or "")),
                        grade = tonumber(j.grade and j.grade.level) or 0,
                        online = false,
                        onDuty = false,
                    }
                end
            end
        end
    elseif fw == "esx" then
        local seen = {}
        for _, sid in ipairs(API.GetPlayers()) do
            local j = API.GetJob(sid)
            if j and j.name == jobName then
                local cid = API.GetPlayerId(sid)
                if cid then
                    seen[cid] = true
                    out[#out + 1] = { cid = cid, name = API.GetName(sid) or cid, grade = tonumber(j.grade) or 0, online = true, onDuty = j.onDuty ~= false }
                end
            end
        end
        if framezero.DB.TableExists("users") then
            for _, r in ipairs(framezero.DB.Query("SELECT identifier, firstname, lastname, job_grade FROM `users` WHERE `job` = ?", { jobName }) or {}) do
                if not seen[r.identifier] then
                    out[#out + 1] = {
                        cid = tostring(r.identifier),
                        name = framezero.Trim((r.firstname or "") .. " " .. (r.lastname or "")),
                        grade = tonumber(r.job_grade) or 0,
                        online = false,
                        onDuty = false,
                    }
                end
            end
        end
    else
        for _, sid in ipairs(API.GetPlayers()) do
            local j = API.GetJob(sid)
            if j and j.name == jobName then
                local cid = API.GetPlayerId(sid)
                if cid then
                    out[#out + 1] = { cid = cid, name = API.GetName(sid) or cid, grade = tonumber(j.grade) or 0, online = true, onDuty = j.onDuty == true }
                end
            end
        end
    end
    table.sort(out, function(a, b)
        if a.grade ~= b.grade then return a.grade > b.grade end
        return tostring(a.name) < tostring(b.name)
    end)
    return out
end

function API.SetJob(target, jobName, grade)
    if not isAllowedResource() then return false end
    if not target or type(jobName) ~= "string" or jobName == "" then return false end
    grade = tonumber(grade) or 0
    local src = isOnline(target) and tonumber(target) or API.GetSource(tostring(target))
    local cid = src and API.GetPlayerId(src) or tostring(target)
    local fw = framework() and framework().name

    if fw == "qbox" then
        local ok = pcall(function() return exports.qbx_core:AddPlayerToJob(cid, jobName, grade) end)
        if ok and src then pcall(function() exports.qbx_core:SetPlayerPrimaryJob(cid, jobName) end) end
        return ok
    elseif fw == "qbcore" then
        local QB = exports["qb-core"]:GetCoreObject()
        local p = src and QB and QB.Functions.GetPlayer(src)
        if p then return p.Functions.SetJob(jobName, grade) == true end
        if framezero.DB.TableExists("players") and QB and QB.Shared and QB.Shared.Jobs then
            local def = QB.Shared.Jobs[jobName]
            local g = def and def.grades and (def.grades[tostring(grade)] or def.grades[grade]) or {}
            local row = {
                name = jobName, label = def and def.label or jobName, payment = g.payment or 0, onduty = false,
                isboss = g.isboss == true, grade = { name = g.name or tostring(grade), level = grade },
            }
            local aff = framezero.DB.Execute("UPDATE `players` SET `job` = ? WHERE `citizenid` = ?", { json.encode(row), cid })
            return (tonumber(aff) or 0) > 0
        end
    elseif fw == "esx" then
        local ESX = exports["es_extended"]:getSharedObject()
        local xPlayer = src and ESX and ESX.GetPlayerFromId(src)
        if xPlayer and xPlayer.setJob then
            xPlayer.setJob(jobName, grade)
            return true
        end
        if framezero.DB.TableExists("users") then
            local aff = framezero.DB.Execute("UPDATE `users` SET `job` = ?, `job_grade` = ? WHERE `identifier` = ?", { jobName, grade, cid })
            return (tonumber(aff) or 0) > 0
        end
    elseif fw == "oxcore" and src then
        local ok, p = pcall(function() return exports.ox_core:GetPlayer(src) end)
        if ok and p and p.setGroup then
            return p.setGroup(jobName, grade > 0 and grade or 1) ~= false
        end
    elseif fw == "ndcore" and src then
        local ok, p = pcall(function() return exports.ND_Core:getPlayer(src) end)
        if ok and p and p.setJob then
            return p.setJob(jobName, grade > 0 and grade or 1) ~= false
        end
    elseif fw == "vrp" then
        local uid = tonumber(cid)
        if uid and vRP and vRP.addUserGroup then
            vRP.addUserGroup(uid, jobName)
            return true
        end
    elseif fw == "aicore" and src then
        return exports["ai-core"]:SetJob(src, jobName, grade) == true
    end
    return false
end

function API.RemoveJob(target, jobName)
    if not isAllowedResource() then return false end
    if not target then return false end
    local src = isOnline(target) and tonumber(target) or API.GetSource(tostring(target))
    local cid = src and API.GetPlayerId(src) or tostring(target)
    local fw = framework() and framework().name

    if fw == "qbox" and jobName then
        local ok, res = pcall(function() return exports.qbx_core:RemovePlayerFromJob(cid, jobName) end)
        return ok and res ~= false
    elseif fw == "vrp" and jobName then
        local uid = tonumber(cid)
        if uid and vRP and vRP.removeUserGroup then
            pcall(vRP.removeUserGroup, uid, jobName)
            pcall(vRP.removeUserGroup, uid, jobName .. "Off")
            return true
        end
        return false
    elseif fw == "oxcore" and src and jobName then
        local ok, p = pcall(function() return exports.ox_core:GetPlayer(src) end)
        if ok and p and p.setGroup then return p.setGroup(jobName, 0) ~= false end
    elseif fw == "aicore" and src and jobName then
        return exports["ai-core"]:RemoveJob(src, jobName) == true
    end
    -- ESX/QBCore têm um job só: não demite quem está em outro job
    -- ESX/QBCore have a single job: does not fire someone who is in another job
    if jobName and src then
        local cur = API.GetJob(src)
        if not cur or cur.name ~= jobName then return false end
    end
    return API.SetJob(target, "unemployed", 0)
end

function API.GetNeeds(src)
    if not isOnline(src) then return { hunger = nil, thirst = nil, stress = nil } end
    src = tonumber(src)
    local hunger, thirst, stress = nil, nil, nil
    local ps = Player(src) and Player(src).state
    if ps then
        if tonumber(ps.hunger) then hunger = math.max(0, math.min(100, math.floor(tonumber(ps.hunger)))) end
        if tonumber(ps.thirst) then thirst = math.max(0, math.min(100, math.floor(tonumber(ps.thirst)))) end
        if tonumber(ps.stress) then stress = math.max(0, math.min(100, math.floor(tonumber(ps.stress)))) end
    end
    local fw = framework() and framework().name
    if fw == "qbcore" or fw == "qbox" or fw == "aicore" then
        local ok, QB = pcall(function() return exports["qb-core"]:GetCoreObject() end)
        local p = ok and QB and QB.Functions and QB.Functions.GetPlayer(src)
        local meta = p and p.PlayerData and p.PlayerData.metadata
        if meta then
            if not hunger and tonumber(meta.hunger) then hunger = math.max(0, math.min(100, math.floor(tonumber(meta.hunger)))) end
            if not thirst and tonumber(meta.thirst) then thirst = math.max(0, math.min(100, math.floor(tonumber(meta.thirst)))) end
            if not stress and tonumber(meta.stress) then stress = math.max(0, math.min(100, math.floor(tonumber(meta.stress)))) end
        end
    elseif fw == "vrp" and vRP then
        local id = API.GetPlayerId(src)
        local uid = id and tonumber(id)
        if uid then
            if not hunger and vRP.getHunger then
                local ok, val = pcall(vRP.getHunger, uid)
                if ok and tonumber(val) then hunger = math.max(0, math.min(100, math.floor(tonumber(val)))) end
            end
            if not thirst and vRP.getThirst then
                local ok, val = pcall(vRP.getThirst, uid)
                if ok and tonumber(val) then thirst = math.max(0, math.min(100, math.floor(tonumber(val)))) end
            end
        end
    end
    if not stress and framezero.IsStarted("framezero-hud") then
        local ok, val = pcall(function() return exports["framezero-hud"]:GetStress(src) end)
        if ok and tonumber(val) then stress = math.max(0, math.min(100, math.floor(tonumber(val)))) end
    end
    return { hunger = hunger, thirst = thirst, stress = stress }
end

-- Gênero do jogador: "Male" ou "Female"
-- Player gender: "Male" or "Female"
function API.GetGender(src)
    if not isOnline(src) then return "Male" end
    local fw = framework() and framework().name
    if fw == "aicore" then
        local ok, c = pcall(function() return exports["ai-core"]:GetCharacter(tonumber(src)) end)
        if ok and type(c) == "table" and c.gender ~= nil then
            return (c.gender == 0 or c.gender == "m" or c.gender == "Male") and "Male" or "Female"
        end
    elseif fw == "qbcore" or fw == "qbox" then
        local QB = exports["qb-core"]:GetCoreObject()
        local p = QB.Functions.GetPlayer(tonumber(src))
        if p and p.PlayerData and p.PlayerData.charinfo then
            return p.PlayerData.charinfo.gender == 0 and "Male" or "Female"
        end
    elseif fw == "esx" then
        local ESX = exports["es_extended"]:getSharedObject()
        local xPlayer = ESX.GetPlayerFromId(tonumber(src))
        if xPlayer then
            local sex = xPlayer.get and xPlayer.get("sex")
            return (sex == "f" or sex == "female" or sex == 1) and "Female" or "Male"
        end
    elseif fw == "oxcore" then
        local ok, p = pcall(function() return exports.ox_core:GetPlayer(tonumber(src)) end)
        local g = ok and p and p.get and (p.get("gender") or p.get("sex"))
        if g == "female" or g == "f" or g == 1 then return "Female" end
    elseif fw == "ndcore" then
        local ok, p = pcall(function() return exports.ND_Core:getPlayer(tonumber(src)) end)
        local g = ok and p and p.gender
        if g == "Female" or g == "female" or g == "f" or g == 1 then return "Female" end
    elseif fw == "vrp" then
        local id = API.GetPlayerId(src)
        if id and vRP and vRP.getUserIdentity then
            local ident = vRP.getUserIdentity(tonumber(id))
            if ident and (ident.sex == "f" or ident.sex == "F" or ident.gender == "f" or ident.gender == "Female") then
                return "Female"
            end
        end
    end
    return "Male"
end

-- Verifica se o jogador está morto / em coma
function API.IsPlayerDead(src)
    if not isOnline(src) then return false end
    local ps = Player(tonumber(src)).state
    if ps and (ps.isDead or ps.dead or ps.isLastStand or ps.inLastStand) then
        return true
    end
    local fw = framework() and framework().name
    if fw == "qbcore" or fw == "qbox" or fw == "aicore" then
        local QB = exports["qb-core"]:GetCoreObject()
        local p = QB.Functions.GetPlayer(tonumber(src))
        if p and p.PlayerData and p.PlayerData.metadata then
            return (p.PlayerData.metadata["isdead"] == true or p.PlayerData.metadata["inlaststand"] == true)
        end
    end
    local ped = GetPlayerPed(tonumber(src))
    if ped and DoesEntityExist(ped) then
        return GetEntityHealth(ped) <= 101
    end
    return false
end

-- Dinheiro / Money
function API.GetMoney(src, account)
    if not isOnline(src) then return 0 end
    account = account or "cash"
    if account == "dirty" and dirtyMoney().item then return API.GetItemCount(src, dirtyMoney().item) end
    return tonumber(framezero.Call("framework", "getMoney", tonumber(src), account)) or 0
end

function API.AddMoney(src, amount, account)
    if not isAllowedResource() then return false end
    amount = framezero.PositiveInt(amount)
    if not amount or not isOnline(src) then return false end
    if Config.MaxMoneyPerCall and Config.MaxMoneyPerCall > 0 and amount > Config.MaxMoneyPerCall then
        framezero.Log("warn", "AddMoney abortado para src %s: quantia %s excede Config.MaxMoneyPerCall (%s)", src, amount, Config.MaxMoneyPerCall)
        return false
    end
    account = account or "cash"
    if account == "dirty" and dirtyMoney().item then return API.AddItem(src, dirtyMoney().item, amount) end
    return framezero.Call("framework", "addMoney", tonumber(src), amount, account) == true
end

function API.RemoveMoney(src, amount, account)
    if not isAllowedResource() then return false end
    amount = framezero.PositiveInt(amount)
    if not amount or not isOnline(src) then return false end
    if Config.MaxMoneyPerCall and Config.MaxMoneyPerCall > 0 and amount > Config.MaxMoneyPerCall then
        framezero.Log("warn", "RemoveMoney abortado para src %s: quantia %s excede Config.MaxMoneyPerCall (%s)", src, amount, Config.MaxMoneyPerCall)
        return false
    end
    account = account or "cash"
    if account == "dirty" and dirtyMoney().item then return API.RemoveItem(src, dirtyMoney().item, amount) end
    return framezero.Call("framework", "removeMoney", tonumber(src), amount, account) == true
end

local function inv(method, ...)
    local adapter = framezero.Active.inventory
    if adapter and adapter[method] then return adapter[method](...) end
    return framezero.Call("framework", method, ...)
end

function API.GetItemCount(src, item, metadata)
    if not isOnline(src) or type(item) ~= "string" then return 0 end
    return tonumber(inv("getItemCount", tonumber(src), item, metadata)) or 0
end

function API.HasItem(src, item, amount, metadata)
    return API.GetItemCount(src, item, metadata) >= (framezero.PositiveInt(amount) or 1)
end

function API.CanCarry(src, item, amount, metadata)
    amount = framezero.PositiveInt(amount)
    if not amount or not isOnline(src) then return false end
    return inv("canCarry", tonumber(src), item, amount, metadata) ~= false
end

function API.AddItem(src, item, amount, metadata)
    if not isAllowedResource() then return false end
    amount = framezero.PositiveInt(amount)
    if not amount or not isOnline(src) or type(item) ~= "string" then return false end
    if Config.MaxItemPerCall and Config.MaxItemPerCall > 0 and amount > Config.MaxItemPerCall then
        framezero.Log("warn", "AddItem abortado para src %s (%s): quantia %s excede Config.MaxItemPerCall (%s)", src, item, amount, Config.MaxItemPerCall)
        return false
    end
    return inv("addItem", tonumber(src), item, amount, metadata) == true
end

function API.RemoveItem(src, item, amount, metadata, slot)
    if not isAllowedResource() then return false end
    amount = framezero.PositiveInt(amount)
    if not amount or not isOnline(src) or type(item) ~= "string" then return false end
    if Config.MaxItemPerCall and Config.MaxItemPerCall > 0 and amount > Config.MaxItemPerCall then
        framezero.Log("warn", "RemoveItem abortado para src %s (%s): quantia %s excede Config.MaxItemPerCall (%s)", src, item, amount, Config.MaxItemPerCall)
        return false
    end
    return inv("removeItem", tonumber(src), item, amount, metadata, slot) == true
end

function API.GetSlot(src, slot)
    slot = tonumber(slot)
    if not isOnline(src) or not slot then return nil end
    local res = inv("getSlot", tonumber(src), slot)
    if type(res) == "table" then return res end
    for _, it in ipairs(API.GetInventory(src)) do
        if tonumber(it.slot) == slot then return it end
    end
    return nil
end

function API.SetItemMetadata(src, slot, metadata)
    if not isAllowedResource() then return false end
    slot = tonumber(slot)
    if not isOnline(src) or not slot or type(metadata) ~= "table" then return false end
    local adapter = framezero.Active.inventory
    if adapter and adapter.setMetadata then
        return adapter.setMetadata(tonumber(src), slot, metadata) ~= false
    end
    if framezero.IsStarted("ox_inventory") then
        return pcall(function() exports.ox_inventory:SetMetadata(tonumber(src), slot, metadata) end)
    end
    if framezero.IsStarted("qs-inventory") and exports["qs-inventory"].SetItemMetadata then
        return pcall(function() exports["qs-inventory"]:SetItemMetadata(tonumber(src), slot, metadata) end)
    end
    if framezero.IsStarted("codem-inventory") and exports["codem-inventory"].SetItemMetadata then
        return pcall(function() exports["codem-inventory"]:SetItemMetadata(tonumber(src), slot, metadata) end)
    end
    if framezero.IsStarted("tgiann-inventory") and exports["tgiann-inventory"].UpdateItemMetadata then
        return pcall(function() exports["tgiann-inventory"]:UpdateItemMetadata(tonumber(src), slot, metadata) end)
    end
    if framezero.IsStarted("origen_inventory") and exports["origen_inventory"].SetItemMetadata then
        return pcall(function() exports["origen_inventory"]:SetItemMetadata(tonumber(src), slot, metadata) end)
    end
    return false
end

function API.GetInventory(src)
    if not isOnline(src) then return {} end
    local list = inv("getInventory", tonumber(src)) or {}
    for _, it in ipairs(list) do it.label = it.label or API.GetItemLabel(it.name) end
    return list
end

function API.GetItemLabel(item)
    return inv("getItemLabel", item) or item
end

function API.GetItemWeight(item)
    return tonumber(inv("getItemWeight", item)) or 0
end

-- Fecha a interface do inventário do jogador (evita telas sobrepostas ao abrir minigames/hacks)
-- Closes the player's inventory interface (avoids overlapping screens when opening minigames/hacks)
function API.CloseInventory(src)
    if not isOnline(src) then return end
    src = tonumber(src)
    if framezero.IsStarted("ox_inventory") and exports["ox_inventory"].closeInventory then
        exports["ox_inventory"]:closeInventory(src)
    elseif framezero.IsStarted("one_inventory") and exports["one_inventory"].CloseInventory then
        pcall(function() exports["one_inventory"]:CloseInventory(src) end)
    elseif framezero.IsStarted("tgiann-inventory") then
        TriggerClientEvent("tgiann-inventory:client:closeInventory", src)
    elseif framezero.IsStarted("origen_inventory") then
        TriggerClientEvent("origen_inventory:client:closeInventory", src)
    elseif framezero.IsStarted("snt-inventory-pro") or framezero.IsStarted("snt-inventory") then
        TriggerClientEvent("snt-inventory:client:close", src)
    elseif framezero.IsStarted("qs-inventory") or framezero.IsStarted("qs-inventory-pro") then
        TriggerClientEvent("qs-inventory:client:closeInventory", src)
    elseif framezero.IsStarted("qb-inventory") then
        TriggerClientEvent("inventory:client:close", src)
    elseif framezero.IsStarted("codem-inventory") then
        TriggerClientEvent("codem-inventory:client:close", src)
    else
        TriggerClientEvent("framezero_bridge:client:closeInventory", src)
    end
    if framezero.IsStarted("heyy_houses") then
        TriggerClientEvent("heyy_houses:closeUI", src)
    end
end

-- Registra um item usável de forma unificada
-- Registers a usable item in a unified way
local function registerUsableNow(item, cb, reapply)
    if type(item) ~= "string" or item == "" or type(cb) ~= "function" then return false end
    local inv = framezero.Active.inventory
    if inv and inv.registerUsable then
        local ok = pcall(inv.registerUsable, item, cb)
        if ok then return true end
    end
    if framezero.IsStarted("ox_inventory") and not reapply then
        local exportName = "use" .. item:gsub("^%l", string.upper)
        exports(exportName, function(event, _item, inventory, slot, data)
            if event == "usingItem" then
                cb(inventory and inventory.id, _item, inventory, slot, data)
            end
        end)
    end
    local fw = framework() and framework().name
    if fw == "aicore" then
        exports["ai-core"]:RegisterUsableItem(item, cb)
    elseif fw == "qbox" then
        exports.qbx_core:CreateUseableItem(item, cb)
    elseif fw == "qbcore" then
        local QB = exports["qb-core"]:GetCoreObject()
        QB.Functions.CreateUseableItem(item, function(src, itemData)
            cb(src, itemData)
        end)
    elseif fw == "esx" then
        local ESX = exports["es_extended"]:getSharedObject()
        ESX.RegisterUsableItem(item, function(src, _, itemData)
            cb(src, itemData)
        end)
    elseif fw == "vrp" then
        if vRP and vRP.defInventoryItem then
            vRP.defInventoryItem(item, item, function(args)
                local src = args.player or args.source
                if src then cb(src, args) end
            end)
        elseif vRP and vRP.actInventoryItem then
            vRP.actInventoryItem(item, function(player)
                cb(player)
            end)
        end
    end
    return true
end

-- Veículos / Vehicles
local function vehicles(method, ...)
    local adapter = framezero.Active.vehicles
    if adapter and adapter[method] then return adapter[method](...) end
    return framezero.Call("framework", method, ...)
end

local PLATE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ0123456789"

function API.GeneratePlate()
    local prefix = Config.VehicleDefaults.PlatePrefix or ""
    local size = math.max(1, (Config.VehicleDefaults.PlateLength or 8) - #prefix)
    for _ = 1, 25 do
        local plate = prefix
        for _ = 1, size do
            local i = math.random(1, #PLATE_CHARS)
            plate = plate .. PLATE_CHARS:sub(i, i)
        end
        if not vehicles("plateExists", plate) then return plate end
    end
    return prefix .. tostring(os.time()):sub(-size)
end

-- target: source online OU id do personagem. Retorna a placa ou false.
-- target: online source OR character id. Returns the plate or false.
function API.GiveVehicle(target, model, opts)
    if not isAllowedResource() then return false end
    if type(model) ~= "string" or model == "" then return false end
    opts = opts or {}
    local id = resolveCharId(target)
    if not id then return false end
    local plate = opts.plate or API.GeneratePlate()
    local ok, finalPlate = vehicles("giveVehicle", id, model, plate, opts)
    local plateAssigned = ok and (finalPlate or plate) or false
    if plateAssigned and opts.keys ~= false and isOnline(target) and framezero.VehicleKeys then
        framezero.VehicleKeys.Give(target, plateAssigned)
    end
    return plateAssigned
end

function API.HasVehicle(target, model)
    local id = resolveCharId(target)
    if not id then return false end
    return vehicles("hasVehicle", id, model) == true
end

-- Proprietário do veículo pela placa (citizenid, identifier ou user_id)
-- Vehicle owner by plate (citizenid, identifier or user_id)
function API.GetVehicleOwner(plate)
    if type(plate) ~= "string" or plate == "" then return nil end
    local trimmed = plate:gsub("^%s*(.-)%s*$", "%1")
    local padded = ("%-8s"):format(trimmed)
    local fw = framework() and framework().name
    local sql, params
    if fw == "esx" then
        sql = "SELECT owner FROM owned_vehicles WHERE plate = ? OR plate = ? LIMIT 1"
        params = { trimmed, padded }
    elseif fw == "vrp" then
        -- vRP/Creative: a placa do veiculo e o registro (registration) do dono.
        -- vRP/Creative: the vehicle plate is the owner's registration.
        sql = "SELECT user_id FROM vrp_user_identities WHERE registration = ? OR registration = ? LIMIT 1"
        params = { trimmed, padded }
    else
        sql = "SELECT citizenid FROM player_vehicles WHERE plate = ? OR plate = ? LIMIT 1"
        params = { trimmed, padded }
    end
    local res = framezero.DB.Scalar(sql, params)
    return res and tostring(res) or nil
end

-- Transfere a propriedade de um veículo entre personagens (fromOwner -> toOwner) por placa.
-- Transfers vehicle ownership between characters (fromOwner -> toOwner) by plate.
function API.TransferVehicleOwnership(plate, fromOwner, toOwner, toSrc)
    if not isAllowedResource() then return false, "forbidden" end
    if type(plate) ~= "string" or plate == "" or not fromOwner or not toOwner then
        return false, "invalid_args"
    end
    local trimmed = plate:gsub("^%s*(.-)%s*$", "%1")
    local padded = ("%-8s"):format(trimmed)
    local fromStr, toStr = tostring(fromOwner), tostring(toOwner)
    if fromStr == "" or toStr == "" or fromStr == toStr then
        return false, "same_owner"
    end

    local fw = framework() and framework().name
    local ok = false
    if fw == "esx" then
        local aff = framezero.DB.Execute(
            "UPDATE `owned_vehicles` SET `owner` = ? WHERE `owner` = ? AND (`plate` = ? OR `plate` = ?)",
            { toStr, fromStr, trimmed, padded }
        )
        ok = (tonumber(aff) or 0) > 0
    elseif fw == "vrp" then
        local fromUid, toUid = tonumber(fromStr) or fromStr, tonumber(toStr) or toStr
        if framezero.DB.TableExists("vrp_vehicles") then
            local aff = framezero.DB.Execute(
                "UPDATE `vrp_vehicles` SET `user_id` = ? WHERE `user_id` = ? AND (`plate` = ? OR `plate` = ?)",
                { toUid, fromUid, trimmed, padded }
            )
            ok = (tonumber(aff) or 0) > 0
        elseif framezero.DB.TableExists("vrp_user_vehicles") then
            local aff = framezero.DB.Execute(
                "UPDATE `vrp_user_vehicles` SET `user_id` = ? WHERE `user_id` = ? AND (`plate` = ? OR `plate` = ?)",
                { toUid, fromUid, trimmed, padded }
            )
            ok = (tonumber(aff) or 0) > 0
        end
    elseif fw == "oxcore" or fw == "ox" then
        local aff = framezero.DB.Execute(
            "UPDATE `vehicles` SET `owner` = ? WHERE `owner` = ? AND (`plate` = ? OR `plate` = ?)",
            { tonumber(toStr) or toStr, tonumber(fromStr) or fromStr, trimmed, padded }
        )
        ok = (tonumber(aff) or 0) > 0
    elseif fw == "ndcore" or fw == "nd" then
        local aff = framezero.DB.Execute(
            "UPDATE `nd_vehicles` SET `owner` = ? WHERE `owner` = ? AND (`plate` = ? OR `plate` = ?)",
            { tonumber(toStr) or toStr, tonumber(fromStr) or fromStr, trimmed, padded }
        )
        ok = (tonumber(aff) or 0) > 0
    else
        local license = isOnline(toSrc) and API.GetIdentifier(tonumber(toSrc), "license") or nil
        if license and license ~= "" then
            local aff = framezero.DB.Execute(
                "UPDATE `player_vehicles` SET `citizenid` = ?, `license` = ? WHERE `citizenid` = ? AND (`plate` = ? OR `plate` = ?)",
                { toStr, license, fromStr, trimmed, padded }
            )
            ok = (tonumber(aff) or 0) > 0
        else
            local aff = framezero.DB.Execute(
                "UPDATE `player_vehicles` SET `citizenid` = ? WHERE `citizenid` = ? AND (`plate` = ? OR `plate` = ?)",
                { toStr, fromStr, trimmed, padded }
            )
            ok = (tonumber(aff) or 0) > 0
        end
    end

    if ok and isOnline(toSrc) and framezero.VehicleKeys then
        pcall(function() framezero.VehicleKeys.Give(tonumber(toSrc), trimmed) end)
    end
    return ok, ok and nil or "transfer_failed"
end

-- Interface
function API.Notify(src, kind, message, duration)
    if not isOnline(src) then return end
    kind, duration = framezero.NotifyType(kind), tonumber(duration) or 5000
    local n = framezero.Active.notify
    if n == "ox_lib" then
        TriggerClientEvent("ox_lib:notify", src, { description = message, type = kind == "info" and "inform" or kind, duration = duration })
    elseif n == "okokNotify" then
        TriggerClientEvent("okokNotify:Alert", src, "", message, duration, kind)
    elseif n == "mythic_notify" then
        TriggerClientEvent("mythic_notify:client:SendAlert", src, { type = kind == "warning" and "inform" or kind, text = message, length = duration })
    elseif n == "wasabi_notify" then
        TriggerClientEvent("wasabi_notify:notify", src, "", message, duration, kind)
    elseif n == "brutal_notify" then
        TriggerClientEvent("brutal_notify:SendAlert", src, "", message, duration, kind)
    elseif n == "codem-notification" then
        TriggerClientEvent("codem-notification:Create", src, message, kind, nil, duration)
    elseif n == "vms_notifyv2" then
        TriggerClientEvent("vms_notifyv2:Notification", src, { title = "", description = message, time = duration, type = kind })
    elseif n == "lation_ui" then
        TriggerClientEvent("lation_ui:notify", src, { message = message, type = kind, duration = duration })
    elseif n == "t-notify" then
        TriggerClientEvent("t-notify:client:Alert", src, { style = kind, message = message, duration = duration })
    elseif n == "17mov_Hud" or n == "gs-notify" or n == "core_notify" or n == "RxNotify" or n == "JustNotify" then
        -- Esses dois só têm export de cliente: o cliente da bridge chama o export / These two only have a client export: the bridge client calls it
        TriggerClientEvent("framezero_bridge:client:notifyProvider", src, n, kind, tostring(message), duration)
    else
        framezero.Call("framework", "notify", tonumber(src), kind, tostring(message), duration)
    end
end
API.NotifyServer = API.Notify

-- Caixa de texto na tela do jogador. Retorna o texto ou nil (cancelou).
-- Text box on the player's screen. Returns the text or nil (cancelled).
function API.Prompt(src, title, placeholder)
    if not isOnline(src) then return nil end
    local text = framezero.Callback.AwaitClient(tonumber(src), "prompt", 120000, title, placeholder or "")
    text = type(text) == "string" and framezero.Trim(text) or ""
    return text ~= "" and text or nil
end

-- Pergunta Sim/Não com teclas (Config.Keys). Retorna true/false.
-- Yes/No question with keys (Config.Keys). Returns true/false.
function API.Request(src, message, timeoutSeconds)
    if not isOnline(src) then return false end
    local ms = (tonumber(timeoutSeconds) or 30) * 1000
    return framezero.Callback.AwaitClient(tonumber(src), "request", ms + 1000, message, ms) == true
end

function API.Revive(src, health)
    if not isOnline(src) then return end
    framezero.Call("framework", "revive", tonumber(src), health)
end

-- Celular
-- Integra com o celular detectado (lb-phone, qb-phone, ...). Se nenhum for
-- detectado, as funções retornam nil/false (e avisam uma vez no console).
-- target: source online OU número do telefone (string).
-- Phone
-- Integrates with the detected phone (lb-phone, qb-phone, ...). If none is
-- detected, the functions return nil/false (and warn once in the console).
-- target: online source OR phone number (string).
local function phoneCall(method, ...)
    if not framezero.Active.phone then return nil end
    return framezero.Call("phone", method, ...)
end

-- Número do telefone do jogador (string) ou nil.
-- Player phone number (string) or nil.
function API.GetPhoneNumber(src)
    if not isOnline(src) then return nil end
    local n = phoneCall("getNumber", tonumber(src))
    return n and tostring(n) or nil
end

function API.IsInCall(src)
    if not isOnline(src) then return false end
    return phoneCall("isInCall", tonumber(src)) == true
end

local function toPhoneNumber(target)
    if isOnline(target) then return API.GetPhoneNumber(target) end
    local n = target ~= nil and tostring(target) or ""
    return n ~= "" and n or nil
end

function API.SendMail(target, data)
    data = data or {}
    local number = toPhoneNumber(target)
    if not number or type(data.message) ~= "string" then return false end
    return phoneCall("sendMail", number, {
        subject = tostring(data.subject or Config.PhoneSender or "FrameZero"),
        message = data.message,
        sender  = tostring(data.sender or Config.PhoneSender or "FrameZero"),
    }) == true
end

function API.SendMessage(target, message, sender)
    if type(message) ~= "string" then return false end
    local src = isOnline(target) and tonumber(target) or nil
    local number = toPhoneNumber(target)
    if not number and not src then return false end
    sender = sender and tostring(sender) or tostring(Config.PhoneSender or "FrameZero")
    return phoneCall("sendMessage", number, tostring(message), sender, src) == true
end

function API.GetSourceByPhoneNumber(number)
    if type(number) ~= "string" and type(number) ~= "number" then return nil end
    return phoneCall("getSourceByNumber", tostring(number))
end

function API.SendPhoneLocation(target, x, y, opts)
    local src = isOnline(target) and tonumber(target) or nil
    local number = toPhoneNumber(target)
    if not number and not src then return false end
    local nx, ny = tonumber(x), tonumber(y)
    if not nx or not ny then return false end
    return phoneCall("sendLocation", number, nx, ny, opts, src) == true
end

function API.EmergencyPhoneAlert(src, data)
    if not isOnline(src) then return false end
    data = type(data) == "table" and data or { content = tostring(data or "") }
    local text = data.content or data.message or data.body
    if type(text) ~= "string" then return false end
    return phoneCall("emergencyAlert", tonumber(src), {
        app     = data.app,
        appId   = data.appId,
        title   = data.title,
        content = text,
        image   = data.image or data.thumbnail or data.icon,
    }) == true
end

function API.PhoneNotify(src, data)
    if not isOnline(src) then return false end
    data = data or {}
    local text = data.content or data.message or data.body
    if type(text) ~= "string" then return false end
    return phoneCall("notify", tonumber(src), {
        app       = data.app,
        appId     = data.appId,
        category  = data.category,
        title     = data.title,
        content   = text,
        message   = text,
        image     = data.image or data.thumbnail,
        thumbnail = data.thumbnail or data.image,
        avatarUrl = data.avatarUrl or data.thumbnail or data.image,
        clickData = data.clickData,
    }) == true
end

function API.HasPhone(src)
    if not isOnline(src) then return false end
    local res = phoneCall("hasPhone", tonumber(src))
    if res ~= nil then return res == true end
    return API.GetPhoneNumber(tonumber(src)) ~= nil
end

function API.GetPhoneContacts(src)
    if not isOnline(src) then return {} end
    local res = phoneCall("getContacts", tonumber(src))
    return type(res) == "table" and res or {}
end

function API.IsPhoneFlightMode(src)
    if not isOnline(src) then return false end
    return phoneCall("isFlightMode", tonumber(src)) == true
end

function API.PhoneNotifyEveryone(data, save)
    if type(data) ~= "table" then return false end
    if phoneCall("notifyEveryone", data, save == true) == true then return true end
    for _, playerId in ipairs(GetPlayers()) do
        local src = tonumber(playerId)
        if src then API.PhoneNotify(src, data) end
    end
    return true
end

-- Registro e controle de Computadores Desktop (Server: framezero_computer, sd-computers)
-- Registration and control of Desktop Computers (Server: framezero_computer, sd-computers)
function API.GetActiveComputer()
    return framezero.ComputerApps and framezero.ComputerApps.ActiveResource and framezero.ComputerApps.ActiveResource() or nil
end

function API.IsComputerStarted()
    return framezero.ComputerApps and framezero.ComputerApps.IsStarted() or false
end

function API.RegisterComputerApp(spec)
    if not framezero.ComputerApps then return false, "ComputerApps unavailable" end
    if type(spec) == "table" and not spec.resource then
        spec.resource = GetInvokingResource() or GetCurrentResourceName()
    end
    return framezero.ComputerApps.Register(spec)
end

function API.UnregisterComputerApp(appId)
    if not framezero.ComputerApps then return false end
    return framezero.ComputerApps.Unregister(appId, GetInvokingResource() or GetCurrentResourceName())
end

function API.SendComputerAppMessage(target, appId, action, data)
    return framezero.ComputerApps and framezero.ComputerApps.SendMessage(target, appId, action, data) or false
end

function API.NotifyComputerApp(target, appId, data)
    return framezero.ComputerApps and framezero.ComputerApps.Notify and framezero.ComputerApps.Notify(target, appId, data) or false
end

function API.SetComputerAppBadge(target, appId, count)
    return framezero.ComputerApps and framezero.ComputerApps.SetBadge and framezero.ComputerApps.SetBadge(target, appId, count) or false
end

function API.OpenComputerApp(src, appId, props)
    return isOnline(src) and framezero.ComputerApps and framezero.ComputerApps.OpenApp and framezero.ComputerApps.OpenApp(src, appId, props) or false
end

function API.CloseComputerApp(src, appId)
    return isOnline(src) and framezero.ComputerApps and framezero.ComputerApps.CloseApp and framezero.ComputerApps.CloseApp(src, appId) or false
end

function API.OpenComputer(src, computerId, opts)
    return isOnline(src) and framezero.ComputerApps and framezero.ComputerApps.OpenComputer and framezero.ComputerApps.OpenComputer(src, computerId, opts) or false
end

function API.CloseComputer(target, message)
    return framezero.ComputerApps and framezero.ComputerApps.CloseComputer and framezero.ComputerApps.CloseComputer(target, message) or false
end

function API.GetComputerSession(src)
    return isOnline(src) and framezero.ComputerApps and framezero.ComputerApps.GetSession and framezero.ComputerApps.GetSession(src) or nil
end

function API.GetComputers()
    return framezero.ComputerApps and framezero.ComputerApps.GetComputers and framezero.ComputerApps.GetComputers() or {}
end

function API.SendComputerMail(mailData)
    return framezero.ComputerApps and framezero.ComputerApps.SendMail and framezero.ComputerApps.SendMail(mailData) or false
end

API.RegisterCallback = framezero.Callback.Register
API.AwaitClient = framezero.Callback.AwaitClient
-- SQL cru só para resources autorizados (Config.AllowedResources)
-- Raw SQL only for authorized resources (Config.AllowedResources)
API.DB = {}
for name, fn in pairs(framezero.DB) do
    if type(fn) == "function" then
        API.DB[name] = function(...)
            if not isAllowedResource() then return nil end
            return fn(...)
        end
    end
end

API.Dispatch = function(data) return framezero.Dispatch.Send(data) end
API.SetDoorState = function(doorId, locked, options) return framezero.Doorlock.SetState(doorId, locked, options) end
API.LogDiscord = function(title, message, opts) return framezero.Logger.LogDiscord(title, message, opts) end
API.Anticheat = framezero.Anticheat

-- Chaves de Veículos / Vehicle Keys
API.GiveVehicleKeys = function(target, plate) return framezero.VehicleKeys and framezero.VehicleKeys.Give(target, plate) end
API.RemoveVehicleKeys = function(target, plate) return framezero.VehicleKeys and framezero.VehicleKeys.Remove(target, plate) end
API.GetPlayerVehicles = function(target)
    local id = resolveCharId(target)
    if not id then return {} end
    return vehicles("getPlayerVehicles", isOnline(target) and tonumber(target) or id, id) or {}
end

-- Banking pessoal & Empresarial (Society)
-- Sem "a and b or c": quando b é false o resultado precisa continuar false (senão a operação roda duas vezes).
-- Personal & Business Banking (Society)
-- Without "a and b or c": when b is false the result must stay false (otherwise the operation runs twice).
API.GetBankBalance = function(src)
    if not isOnline(src) then return 0 end
    if framezero.Banking then return framezero.Banking.GetBalance(src) end
    return API.GetMoney(src, "bank")
end
API.AddBankMoney = function(src, amount, reason)
    if not isAllowedResource() or not isOnline(src) then return false end
    if framezero.Banking then return framezero.Banking.AddMoney(src, amount, reason) == true end
    return API.AddMoney(src, amount, "bank")
end
API.RemoveBankMoney = function(src, amount, reason)
    if not isAllowedResource() or not isOnline(src) then return false end
    if framezero.Banking then return framezero.Banking.RemoveMoney(src, amount, reason) == true end
    return API.RemoveMoney(src, amount, "bank")
end

API.GetSocietyMoney = function(name) return framezero.Society and framezero.Society.GetMoney(name) or 0 end
API.AddSocietyMoney = function(name, amount, reason)
    if not isAllowedResource() or not framezero.Society then return false end
    return framezero.Society.AddMoney(name, amount, reason) == true
end
API.RemoveSocietyMoney = function(name, amount, reason)
    if not isAllowedResource() or not framezero.Society then return false end
    return framezero.Society.RemoveMoney(name, amount, reason) == true
end
API.GetPendingInvoices = function(src)
    if not isOnline(src) or not framezero.Billing then return {} end
    return framezero.Billing.GetPendingInvoices(src) or {}
end
API.PayInvoice = function(src, invoiceId, sys)
    if not isAllowedResource() or not isOnline(src) or not framezero.Billing then return false end
    return framezero.Billing.PayInvoice(src, invoiceId, sys) == true
end

-- Propriedades (Housing) · Prisão (Jail) · Tablets · Smartwatch · AirPods
-- Properties (Housing) · Jail · Tablets · Smartwatch · AirPods
API.GetOwnedProperties = function(src) return isOnline(src) and (framezero.Housing and framezero.Housing.GetOwnedProperties(src) or {}) or {} end
API.HasPropertyAccess = function(src, propId) return isOnline(src) and (framezero.Housing and framezero.Housing.HasPropertyAccess(src, propId) or false) or false end
API.CanJail = function() return framezero.Jail and framezero.Jail.IsAvailable() or false end
API.JailPlayer = function(target, minutes, reason, officer)
    if not isAllowedResource() or not framezero.Jail then return false end
    return framezero.Jail.SendToJail(target, minutes, reason, officer) == true
end
API.NotifyTablet = function(src, data) return isOnline(src) and (framezero.Tablet and framezero.Tablet.Notify(src, data) or false) or false end
API.GetActiveTablet = function() return framezero.Tablet and framezero.Tablet.ActiveResource() or nil end
API.AddTabletDispatch = function(data) return framezero.Tablet and framezero.Tablet.Dispatch and framezero.Tablet.Dispatch(data) or false end
API.NotifySmartwatch = function(src, data) return isOnline(src) and (framezero.Smartwatch and framezero.Smartwatch.Notify(src, data) or false) or false end
API.GetActiveSmartwatch = function() return framezero.Smartwatch and framezero.Smartwatch.ActiveResource() or nil end
API.GetSmartwatchVitals = function(src) return isOnline(src) and (framezero.Smartwatch and framezero.Smartwatch.GetVitals(src) or nil) or nil end
API.UseSmartwatch = function(src, item) return isOnline(src) and (framezero.Smartwatch and framezero.Smartwatch.UseItem and framezero.Smartwatch.UseItem(src, item) or false) or false end
API.GetActiveAirpods = function() return framezero.Airpods and framezero.Airpods.ActiveResource() or nil end
API.IsWearingAirpods = function(src) return isOnline(src) and (framezero.Airpods and framezero.Airpods.IsWearing(src) or false) or false end
API.GetAirpodsState = function(src) return isOnline(src) and (framezero.Airpods and framezero.Airpods.GetState(src) or nil) or nil end
API.SetAirpodsState = function(src, modelKind, equipped) return isOnline(src) and (framezero.Airpods and framezero.Airpods.SetState(src, modelKind, equipped) or false) or false end
API.UseAirpods = function(src, kind) return isOnline(src) and (framezero.Airpods and framezero.Airpods.UseItem(src, kind) or false) or false end

API.RegisterStash = function(id, label, slots, maxWeight, owner)
    if not isAllowedResource() then return false end
    return framezero.Stashes and framezero.Stashes.Register(id, label, slots, maxWeight, owner) or false
end
API.StashCount = function(id, item) return framezero.Stashes and framezero.Stashes.Count(id, item) or 0 end
API.StashAdd = function(id, item, count, metadata)
    if not isAllowedResource() then return false end
    return framezero.Stashes and framezero.Stashes.Add(id, item, count, metadata) or false
end
API.StashRemove = function(id, item, count, metadata)
    if not isAllowedResource() then return false end
    return framezero.Stashes and framezero.Stashes.Remove(id, item, count, metadata) or false
end

-- Extensões: dinheiro seguro, ledger, inventário em lote, jobs e contagens / Extensions: safe money, ledger, batch inventory, jobs and counts

-- Itens usáveis: guardados e reaplicados quando o inventário/framework reinicia
-- Usable items: stored and reapplied when the inventory/framework restarts
local usableRegistry = {}

function API.RegisterUsableItem(item, cb)
    -- O callback de outra resource pode chegar como referência chamável do Cfx.
    -- The callback from another resource may arrive as a callable Cfx reference.
    if type(cb) == "table" and rawget(cb, "__cfx_functionReference") then
        local ref = cb
        cb = function(...) return ref(...) end
    end
    if type(item) ~= "string" or item == "" or type(cb) ~= "function" then return false end
    usableRegistry[item] = { cb = cb, res = GetInvokingResource() }
    return registerUsableNow(item, cb)
end

local REAPPLY_ON_START = {
    "ox_inventory", "qs-inventory", "qs-inventory-pro", "snt-inventory", "snt-inventory-pro",
    "qb-inventory", "ai-inventory", "ai-core", "qb-core", "qbx_core", "es_extended",
}

AddEventHandler("onServerResourceStart", function(res)
    if res == framezero.Resource then return end
    local match = false
    for _, name in ipairs(REAPPLY_ON_START) do
        if name == res then match = true break end
    end
    if not match then return end
    CreateThread(function()
        Wait(2000)
        for item, entry in pairs(usableRegistry) do
            pcall(registerUsableNow, item, entry.cb, true)
        end
    end)
end)

-- Dinheiro seguro
-- Referência de conta: { source = 12, account = "bank" } ou { owner = "job"|"gang", id = "police", account = "bank" }
-- Shared money
-- Account reference: { source = 12, account = "bank" } or { owner = "job"|"gang", id = "police", account = "bank" }
function API.TransferMoney(from, to, amount, reason, fee)
    if not isAllowedResource() then return false end
    return framezero.Transfer.Money(from, to, amount, reason, fee)
end

-- { rows = { { id, amount, balance, reason, actor, at } }, next = <id> | nil }  (mais novo primeiro)
-- { rows = { { id, amount, balance, reason, actor, at } }, next = <id> | nil }  (newest first)
function API.GetAccountHistory(ref, query)
    if not isAllowedResource() then return { rows = {} } end
    return framezero.Ledger.GetHistory(ref, query)
end

function API.GetSharedMoney(kind, id, account)
    return framezero.SharedMoney.Get(kind, id, account)
end

function API.AddSharedMoney(kind, id, amount, reason, account)
    if not isAllowedResource() then return false end
    return framezero.SharedMoney.Add(kind, id, amount, reason, account)
end

function API.RemoveSharedMoney(kind, id, amount, reason, account)
    if not isAllowedResource() then return false end
    return framezero.SharedMoney.Remove(kind, id, amount, reason, account)
end

-- Inventário em lote
-- items = { { name = "water", count = 2, metadata = {} }, ... }: valida peso e espaço de todos juntos.
-- Batch inventory
-- items = { { name = "water", count = 2, metadata = {} }, ... }: validates weight and space of all together.
function API.CanCarryItems(src, items)
    if not isOnline(src) or type(items) ~= "table" or #items == 0 then return false end
    src = tonumber(src)

    local list, merged = {}, {}
    for _, it in ipairs(items) do
        local name = it.name or it.item
        local count = framezero.PositiveInt(it.count or it.amount)
        if type(name) ~= "string" or not count then return false end
        if it.metadata == nil and merged[name] then
            merged[name].count = merged[name].count + count
        else
            local entry = { name = name, count = count, metadata = it.metadata }
            list[#list + 1] = entry
            if it.metadata == nil then merged[name] = entry end
        end
    end

    local adapter = framezero.Active.inventory
    if adapter and adapter.canCarryItems then
        local ok, res = pcall(adapter.canCarryItems, src, list)
        if ok and res ~= nil then return res == true end
    end
    local fw = framework()
    if fw and fw.canCarryItems then
        local ok, res = pcall(fw.canCarryItems, src, list)
        if ok and res ~= nil then return res == true end
    end

    -- Alternativa: peso total (quando o inventário informa) + checagem item a item
    -- Alternative: total weight (when the inventory reports it) + item-by-item check
    if adapter and adapter.canCarryWeight then
        local total = 0
        for _, it in ipairs(list) do total = total + API.GetItemWeight(it.name) * it.count end
        local ok, res = pcall(adapter.canCarryWeight, src, total)
        if ok and res == false then return false end
    end
    for _, it in ipairs(list) do
        if not API.CanCarry(src, it.name, it.count, it.metadata) then return false end
    end
    return true
end

-- Grava o inventário do jogador agora (antes de venda, apreensão etc.). cb(true|false).
-- Saves the player's inventory now (before a sale, seizure, etc.). cb(true|false).
function API.SaveInventory(src, cb)
    local function done(v)
        if type(cb) == "function" then pcall(cb, v == true) end
    end
    if not isOnline(src) then return done(false) end
    local adapter = framezero.Active.inventory
    local fn = (adapter and adapter.saveInventory) or (framework() and framework().saveInventory)
    if not fn then return done(false) end
    local finished = false
    local ok = pcall(fn, tonumber(src), function(saved)
        if finished then return end
        finished = true
        done(saved)
    end)
    if not ok then return done(false) end
    SetTimeout(10000, function()
        if finished then return end
        finished = true
        done(false)
    end)
end

function API.SetMaxWeight(src, grams)
    if not isAllowedResource() then return false end
    grams = tonumber(grams)
    if not isOnline(src) or not grams or grams <= 0 then return false end
    return inv("setMaxWeight", tonumber(src), math.floor(grams)) == true
end

function API.ClearInventory(src)
    if not isAllowedResource() then return false end
    if not isOnline(src) then return false end
    return inv("clearInventory", tonumber(src)) == true
end

-- Jobs, duty e contagens
-- Lista de jobs do jogador: { { name, label, grade, gradeLabel, onDuty } } (o primeiro é o atual)
-- Jobs, duty and counts
-- List of the player's jobs: { { name, label, grade, gradeLabel, onDuty } } (the first is the current one)
function API.GetJobs(src)
    if not isOnline(src) then return {} end
    local list = framework() and framework().getJobs and framezero.Call("framework", "getJobs", tonumber(src))
    if type(list) == "table" and #list > 0 then return list end
    local job = API.GetJob(src)
    return job and { job } or {}
end

function API.GetOnDutyCount(jobName)
    if type(jobName) ~= "string" or jobName == "" then return 0 end
    if framework() and framework().onDutyCount then
        local n = tonumber(framezero.Call("framework", "onDutyCount", jobName))
        if n then return n end
    end
    local count = 0
    for _, src in ipairs(API.GetPlayers()) do
        local job = API.GetJob(src)
        if job and job.name == jobName and job.onDuty ~= false then count = count + 1 end
    end
    return count
end

-- Mudança na contagem de um item. Só informa onde o inventário avisa (ai-core): ReportsItemCounts()
-- retorna false nos demais; nesse caso o script precisa manter o próprio fallback.
-- Change in an item count. It only reports where the inventory notifies (ai-core): ReportsItemCounts()
-- returns false on the others; in that case the script must keep its own fallback.
local countHandlers = {}

function API.ReportsItemCounts()
    if not framezero.IsStarted("ai-core") or not exports["ai-core"].ReportsItemCounts then return false end
    local ok, res = pcall(function() return exports["ai-core"]:ReportsItemCounts() == true end)
    return ok and res == true
end

function API.OnItemCount(handler)
    if type(handler) ~= "function" then return false end
    countHandlers[#countHandlers + 1] = { cb = handler, res = GetInvokingResource() }
    return true
end

AddEventHandler("ai-core:itemCount", function(src, changes)
    if type(src) ~= "number" or type(changes) ~= "table" or #countHandlers == 0 then return end
    for _, c in ipairs(changes) do
        if type(c) == "table" and type(c[1]) == "string" and type(c[2]) == "number" then
            runCallbacks(countHandlers, "OnItemCount", src, c[1], c[2], tonumber(c[3]) or 0)
        end
    end
end)

AddEventHandler("onResourceStop", function(res)
    if res == framezero.Resource then return end
    for i = #countHandlers, 1, -1 do
        if countHandlers[i].res == res then table.remove(countHandlers, i) end
    end
    for item, entry in pairs(usableRegistry) do
        if entry.res == res then usableRegistry[item] = nil end
    end
end)

-- Limitador: true quando ainda cabe na janela. Ex.: API.RateLimit(src, "abrirLoja", 3, 10000)
-- Limiter: true while there is still room in the window. E.g.: API.RateLimit(src, "openShop", 3, 10000)
function API.RateLimit(src, key, limit, windowMs)
    return framezero.RateLimit.Allow(src, key, limit, windowMs)
end

-- Segurança (distanceCheck), Aparência, Clima, Médico, Shops, RegisterItems, Versão e Utilitários
-- Security (distanceCheck), Appearance, Weather, Medical, Shops, RegisterItems, Version and Utilities
API.DistanceCheck = function(src, coords, radius, origin) return framezero.Security and framezero.Security.DistanceCheck(src, coords, radius, origin) or false end
API.GetAppearance = function(src) return framezero.Appearance and framezero.Appearance.Get(src) or nil end
API.SaveAppearance = function(src, data)
    if not isAllowedResource() then return false end
    return framezero.Appearance and framezero.Appearance.Save(src, data) or false
end
API.SetWeather = function(weatherType, transition)
    if not isAllowedResource() then return false end
    return framezero.Weather and framezero.Weather.SetWeather(weatherType, transition) or false
end
API.SetTime = function(hour, minute)
    if not isAllowedResource() then return false end
    return framezero.Weather and framezero.Weather.SetTime(hour, minute) or false
end
API.SetTimeFreeze = function(frozen)
    if not isAllowedResource() then return false end
    return framezero.Weather and framezero.Weather.SetFreeze(frozen) or false
end
API.Heal = function(src, amount) return framezero.Medical and framezero.Medical.Heal(src, amount) or false end
API.MedicalRevive = function(src) return framezero.Medical and framezero.Medical.Revive(src) or false end
API.OnPlayerDeath = function(cb) return framezero.Medical and framezero.Medical.OnPlayerDeath(cb) or false end
API.OnPlayerRevive = function(cb) return framezero.Medical and framezero.Medical.OnPlayerRevive(cb) or false end
API.RegisterShop = function(id, def)
    if not isAllowedResource() then return false end
    return framezero.Shops and framezero.Shops.Register(id, def) or false
end
API.OpenShop = function(src, id) return framezero.Shops and framezero.Shops.Open(src, id) or false end
API.BuyFromShop = function(src, shopId, itemName, count, account)
    if not isAllowedResource() then return false, "forbidden" end
    return framezero.Shops and framezero.Shops.Buy(src, shopId, itemName, count, account) or false, "unavailable"
end
API.RegisterItems = function(items)
    if not isAllowedResource() then return false end
    return framezero.ItemsRegistry and framezero.ItemsRegistry.Register(items) or false
end
API.RequireVersion = framezero.RequireVersion
API.OnSettings = framezero.OnSettings
API.SetSetting = framezero.SetSetting
API.Utils = framezero.Utils
API.Hooks = framezero.Hooks
API.Cooldown = framezero.Cooldown
API.Require = framezero.Require

-- Voz e Som 3D / Voice and 3D Sound
API.SetCallChannel = function(src, ch) return framezero.Voice and framezero.Voice.SetCallChannel(src, ch) or false end
API.SetRadioChannel = function(src, ch) return framezero.Voice and framezero.Voice.SetRadioChannel(src, ch) or false end
API.SetVoiceMute = function(src, muted) return framezero.Voice and framezero.Voice.SetMute(src, muted) or false end
API.PlaySound3D = function(target, name, vol, coords, dist) return framezero.Sound and framezero.Sound.Play(target, name, vol, coords, dist) or false end
API.PlaySoundWithin = function(coords, radius, name, vol) return framezero.Sound and framezero.Sound.PlayWithin(coords, radius, name, vol) or false end

-- Coins, Leveling/XP e Prefs / Coins, Leveling/XP and Prefs
API.GetCoins = function(src) return framezero.Coins and framezero.Coins.Get(src) or 0 end
API.AddCoins = function(src, amt)
    if not isAllowedResource() then return false end
    return framezero.Coins and framezero.Coins.Add(src, amt) or false
end
API.RemoveCoins = function(src, amt)
    if not isAllowedResource() then return false end
    return framezero.Coins and framezero.Coins.Remove(src, amt) or false
end
API.GetXP = function(src, skill) return framezero.Leveling and framezero.Leveling.GetXP(src, skill) or 0 end
API.GetLevel = function(src, skill, step) return framezero.Leveling and framezero.Leveling.GetLevel(src, skill, step) or 1 end
API.AddXP = function(src, amt, skill)
    if not isAllowedResource() then return false end
    return framezero.Leveling and framezero.Leveling.AddXP(src, amt, skill) or false
end
API.GetPref = function(src, key, def)
    if not framezero.Prefs then return def end
    return framezero.Prefs.Get(src, key, def) -- preserva valores false / keeps false values
end
API.SetPref = function(src, key, val) return framezero.Prefs and framezero.Prefs.Set(src, key, val) or false end

-- Daily, Payout, Logger extras & Cron / Daily, Payout, Logger providers & Cron
API.CanClaimDaily = function(src, key, cd)
    if not framezero.Daily then return false, 0 end
    return framezero.Daily.CanClaim(src, key, cd) -- pode resgatar, segundos restantes / can claim, seconds remaining
end
API.MarkDailyClaimed = function(src, key) return framezero.Daily and framezero.Daily.MarkClaimed(src, key) or false end
API.GivePayout = function(src, reward)
    if not isAllowedResource() then return false end
    return framezero.Payout and framezero.Payout.Give(src, reward) or false
end
API.LogFivemanage = function(event, msg, meta) return framezero.Logger and framezero.Logger.Fivemanage and framezero.Logger.Fivemanage(event, msg, meta) or false end
API.LogDatadog = function(event, msg, tags) return framezero.Logger and framezero.Logger.Datadog and framezero.Logger.Datadog(event, msg, tags) or false end
API.LogLoki = function(event, msg, labels) return framezero.Logger and framezero.Logger.Loki and framezero.Logger.Loki(event, msg, labels) or false end
API.Cron = framezero.Cron

-- Licenças & Sorteio de Loot / Licenses & Loot Roller
API.HasLicense = function(src, licenseType) return framezero.License and framezero.License.Has(src, licenseType) or false end
API.AddLicense = function(src, licenseType)
    if not isAllowedResource() then return false end
    return framezero.License and framezero.License.Add(src, licenseType) or false
end
API.RemoveLicense = function(src, licenseType)
    if not isAllowedResource() then return false end
    return framezero.License and framezero.License.Remove(src, licenseType) or false
end
API.RollLoot = function(lootTable, rolls) return framezero.Loot and framezero.Loot.Roll(lootTable, rolls) or {} end

-- Migrations de SQL e persistência / SQL migrations and persistence
API.ApplyMigration = function(name, statements)
    if not isAllowedResource() then return false end
    return framezero.Migrations and framezero.Migrations.Apply(name, statements) or false
end
API.RegisterMigration = function(name, statements, cb)
    if not isAllowedResource() then return false end
    return framezero.Migrations and framezero.Migrations.Register(name, statements, cb) or false
end
API.FlushProgression = function()
    if not isAllowedResource() then return false end
    return framezero.Progression and framezero.Progression.Flush() or false
end
API.IsProgressionPersistent = function() return framezero.Progression and framezero.Progression.IsPersistent() or false end

-- Grupos de jogadores / Player groups
API.GetPlayerGroup = function(src) return framezero.Groups and framezero.Groups.GetPlayerGroup(src) end
API.GetGroupMembers = function(groupId) return framezero.Groups and framezero.Groups.GetMembers(groupId) or {} end
API.IsGroupLeader = function(src) return framezero.Groups and framezero.Groups.IsLeader(src) or false end
API.NotifyGroup = function(src, payload) return framezero.Groups and framezero.Groups.Notify(src, payload) or false end
API.TriggerGroupEvent = function(eventName, src, ...)
    if not isAllowedResource() then return false end
    return framezero.Groups and framezero.Groups.TriggerEvent(eventName, src, ...) or false
end
API.SetGroupJobStatus = function(src, status) return framezero.Groups and framezero.Groups.SetJobStatus(src, status) or false end

function API.Info()
    return {
        version = framezero.Version,
        framework = framezero.Active.framework and framezero.Active.framework.name,
        inventory = framezero.Active.inventory and framezero.Active.inventory.name or "framework",
        vehicles = framezero.Active.vehicles and framezero.Active.vehicles.name or "framework",
        phone = framezero.Active.phone and framezero.Active.phone.name or "nenhum",
        tablet = framezero.Tablet and framezero.Tablet.ActiveResource() or "nenhum",
        computer = framezero.ComputerApps and framezero.ComputerApps.ActiveResource and framezero.ComputerApps.ActiveResource() or "nenhum",
        smartwatch = framezero.Smartwatch and framezero.Smartwatch.ActiveResource() or "nenhum",
        airpods = framezero.Airpods and framezero.Airpods.ActiveResource() or "nenhum",
        dispatch = framezero.Active.dispatch and framezero.Active.dispatch.name or (Config.Dispatch or "auto"),
        doorlock = framezero.Active.doorlock and framezero.Active.doorlock.name or (Config.Doorlock or "auto"),
        appearance = framezero.Appearance and framezero.Appearance.GetName() or "none",
        weather = framezero.Weather and framezero.Weather.GetName() or "none",
        medical = framezero.Medical and framezero.Medical.GetName() or "framework",
        notify = framezero.Active.notify,
        vrpFlavor = framezero.Active.framework and framezero.Active.framework.flavor and framezero.Active.framework.flavor() or nil,
        vrpFunctions = framezero.Active.framework and framezero.Active.framework.functions and framezero.Active.framework.functions() or nil,
    }
end

framezero.Callback.Register("info", function()
    while not framezero.Ready do Wait(100) end
    return API.Info()
end)

framezero.Callback.Register("framezero_bridge:clientJob", function(src)
    while not framezero.Ready do Wait(50) end
    return API.GetJob(src)
end)

framezero.Callback.Register("framezero_bridge:clientNeeds", function(src)
    while not framezero.Ready do Wait(50) end
    return API.GetNeeds(src)
end)

-- Replicated override for resources using the bridge.
-- Override replicado para resources que usam a bridge.
function API.GetLocale()
    return GetConvar('framezero_locale', Config.Locale or 'pt-br')
end

-- Versão da bridge / Bridge version
function API.GetVersion()
    return framezero.Version
end

local Public = {}
for name, fn in pairs(API) do
    if type(fn) == "function" then
        Public[name] = function(...)
            local custom = framezero.Custom[name]
            if custom then return custom(...) end
            return fn(...)
        end
    else
        Public[name] = fn
    end
end
framezero.API = Public

exports("GetFramezero", function() return Public end)
exports("IsReady", function() return framezero.Ready end)

-- Exports diretos de toda a API: exports.framezero_bridge:NomeDaFuncao(...), inclusive para JS e C#.
-- O resource que chama vale como invocador, então Config.AllowedResources continua valendo.
-- Direct exports for the whole API: exports.framezero_bridge:FunctionName(...), including JS and C#.
-- The calling resource is the invoker, so Config.AllowedResources keeps applying.
local EXPORT_RESERVED = { GetFramezero = true, IsReady = true, UseRegisteredItem = true }
for name, fn in pairs(Public) do
    if type(fn) == "function" and not EXPORT_RESERVED[name] then
        exports(name, fn)
    end
end
-- Funções de namespaces viram NamespaceFuncao: CronEvery, HooksRegister, CooldownSet, UtilsFormatCurrency
-- Namespace functions become NamespaceFunction: CronEvery, HooksRegister, CooldownSet, UtilsFormatCurrency
for _, ns in ipairs({ "Hooks", "Cooldown", "Cron", "Utils" }) do
    if type(Public[ns]) == "table" then
        for fname, fn in pairs(Public[ns]) do
            if type(fn) == "function" and not EXPORT_RESERVED[ns .. fname] then exports(ns .. fname, fn) end
        end
    end
end

-- Inicialização / Initialization
local FRAMEWORK_RESOURCES = { "qbx_core", "qb-core", "es_extended", "ox_core", "ND_Core", "ai-core", "tnet_core", "nfw", "kora_core", "whip_core", Config.Vrp.Resource }

local function selectAdapter(kind, forced, fallback)
    if forced == "framework" then return nil end
    local adapter = framezero.SelectAdapter(kind, forced)
    if adapter and adapter.init and not adapter.init() then
        framezero.Log("error", framezero.L("adapter_failed"), kind, adapter.name)
        return nil
    end
    if not adapter and fallback then framezero.Log("debug", framezero.L("adapter_none"), kind, fallback) end
    return adapter
end

local function checkUpdate()
    if not Config.UpdateCheck or Config.UpdateUrl == "" then return end
    PerformHttpRequest(Config.UpdateUrl, function(status, body)
        if status ~= 200 or not body then return end
        local ok, data = pcall(json.decode, body)
        if ok and data and data.version and data.version ~= framezero.Version then
            framezero.Log("warn", framezero.L("update_available"), data.version, framezero.Version)
        end
    end, "GET")
end

CreateThread(function()
    -- Dá tempo para o framework terminar de subir quando a ordem do server.cfg estiver errada
    -- Gives the framework time to finish starting when the server.cfg order is wrong
    for _ = 1, 50 do
        local starting = false
        for _, res in ipairs(FRAMEWORK_RESOURCES) do
            if GetResourceState(res) == "starting" then starting = true end
        end
        if not starting then break end
        Wait(200)
    end

    framezero.Active.framework = selectAdapter("framework", Config.Framework)
    if not framezero.Active.framework then
        framezero.Active.framework = framezero.Adapters.framework.standalone
        framezero.Active.framework.init()
    end
    framezero.Active.inventory = selectAdapter("inventory", Config.Inventory, "framework")
    framezero.Active.vehicles = selectAdapter("vehicles", Config.Vehicles, "framework")
    if Config.Phone ~= "none" then framezero.Active.phone = selectAdapter("phone", Config.Phone) end
    if Config.Dispatch and Config.Dispatch ~= "none" then framezero.Active.dispatch = selectAdapter("dispatch", Config.Dispatch) end
    if Config.Doorlock and Config.Doorlock ~= "none" then framezero.Active.doorlock = selectAdapter("doorlock", Config.Doorlock) end
    if Config.Notify ~= "auto" then
        framezero.Active.notify = Config.Notify
    elseif framezero.GetProviderOverride("server", "notify") then
        framezero.Active.notify = framezero.GetProviderOverride("server", "notify")
    elseif framezero.Active.framework.name ~= "vrp" and framezero.IsStarted("ox_lib") and not framezero.IsProviderDisabled("server", "notify", "ox_lib") then
        framezero.Active.notify = "ox_lib"
    elseif framezero.IsStarted("wasabi_notify") then
        framezero.Active.notify = "wasabi_notify"
    elseif framezero.IsStarted("brutal_notify") then
        framezero.Active.notify = "brutal_notify"
    elseif framezero.IsStarted("codem-notification") then
        framezero.Active.notify = "codem-notification"
    elseif framezero.IsStarted("vms_notifyv2") then
        framezero.Active.notify = "vms_notifyv2"
    elseif framezero.IsStarted("lation_ui") then
        framezero.Active.notify = "lation_ui"
    elseif framezero.IsStarted("t-notify") then
        framezero.Active.notify = "t-notify"
    elseif framezero.IsStarted("17mov_Hud") then
        framezero.Active.notify = "17mov_Hud"
    elseif framezero.IsStarted("gs-notify") then
        framezero.Active.notify = "gs-notify"
    elseif framezero.IsStarted("core_notify") then
        framezero.Active.notify = "core_notify"
    elseif framezero.IsStarted("RxNotify") then
        framezero.Active.notify = "RxNotify"
    elseif framezero.IsStarted("JustNotify") then
        framezero.Active.notify = "JustNotify"
    elseif framezero.IsStarted("okokNotify") then
        framezero.Active.notify = "okokNotify"
    elseif framezero.IsStarted("mythic_notify") then
        framezero.Active.notify = "mythic_notify"
    else
        framezero.Active.notify = "framework"
    end

    for _, res in ipairs(FRAMEWORK_RESOURCES) do
        if GetResourceState(res) == "stopped" then
            framezero.Log("warn", framezero.L("start_order"), res)
        end
    end

    if framezero.DB and framezero.DB.WaitReady and (framezero.IsStarted("oxmysql") or framezero.IsStarted("mysql-async") or framezero.IsStarted("ghmattimysql")) then
        framezero.DB.WaitReady(15000)
    end

    framezero.Ready = true
    local info = API.Info()
    framezero.Banner({
        framezero.L("started", info.version, info.framework .. (info.vrpFlavor and (" · " .. info.vrpFlavor) or ""), info.inventory, info.vehicles, info.notify),
    })
    checkUpdate()
end)
