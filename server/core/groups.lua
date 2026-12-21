--[[
    FRAMEZERO BRIDGE - GRUPOS DE JOGADORES / PLAYER GROUPS

    [PT] Leitura e avisos de grupos para scripts de assalto e trabalho em equipe. Suporta slrn_groups,
         ps-playergroups e qb-phone (fork Renewed), que expõem os mesmos exports. Sem nenhum deles, cada
         jogador é um grupo de um só membro (modo standalone).
    [EN] Group reading and notifications for heist and teamwork scripts. Supports slrn_groups,
         ps-playergroups and qb-phone (Renewed fork), which expose the same exports. Without any of them,
         each player is a group of one (standalone mode).
]]

framezero = framezero or {}
framezero.Groups = framezero.Groups or {}

-- Ordem importa: alguns scripts expõem os mesmos exports / Order matters: some scripts expose the same exports
local PROVIDERS = { "slrn_groups", "ps-playergroups", "qb-phone" }

local function provider()
    local forced = Config.Groups
    if type(forced) == "string" and forced ~= "auto" then
        if forced == "none" then return nil end
        return framezero.IsStarted(forced) and forced or nil
    end
    for _, name in ipairs(PROVIDERS) do
        if framezero.IsStarted(name) then return name end
    end
    return nil
end

-- Chama um export do provider; devolve ok, resultado (ok=false se não existir ou falhar) / Calls a provider export; returns ok, result (ok=false if missing or failing)
local function call(name, fn, ...)
    local args = table.pack(...)
    local ok, res = pcall(function() return exports[name][fn](exports[name], table.unpack(args, 1, args.n)) end)
    return ok, res
end

function framezero.Groups.GetName()
    return provider() or "standalone"
end

--- Id do grupo do jogador / The player's group id (standalone: the player itself).
function framezero.Groups.GetPlayerGroup(src)
    src = tonumber(src)
    if not src or not GetPlayerName(src) then return nil end
    local p = provider()
    if p then
        local ok, g = call(p, "GetPlayerGroup", src)
        if ok and g ~= nil then return g end
    end
    return p == nil and src or nil
end

--- Membros do grupo (lista de sources) / Group members (list of sources).
function framezero.Groups.GetMembers(groupId)
    if groupId == nil then return {} end
    local p = provider()
    if p then
        local ok, list = call(p, "GetGroupMembers", groupId)
        if ok and type(list) == "table" then return list end
        return {}
    end
    return tonumber(groupId) and { tonumber(groupId) } or {}
end

--- O jogador é líder do grupo? / Is the player the group leader?
function framezero.Groups.IsLeader(src)
    src = tonumber(src)
    if not src or not GetPlayerName(src) then return false end
    local p = provider()
    if p then
        local ok, leader = call(p, "IsPlayerGroupLeader", src)
        return ok and leader == true
    end
    return true
end

--- Avisa todo o grupo do jogador / Notifies the whole group of a player.
--- payload = { title?, description, type? }
function framezero.Groups.Notify(src, payload)
    src = tonumber(src)
    if not src or type(payload) ~= "table" then return false end
    local p = provider()
    if p and (call(p, "NotifyGroup", src, payload)) then return true end
    -- Sem provider (ou sem o export): avisa cada membro pela bridge / No provider (or export): notify each member through the bridge
    local group = framezero.Groups.GetPlayerGroup(src)
    local members = group ~= nil and framezero.Groups.GetMembers(group) or { src }
    if #members == 0 then members = { src } end
    for _, member in ipairs(members) do
        framezero.API.Notify(member, payload.type or "info", tostring(payload.description or payload.title or ""), 5000)
    end
    return true
end

--- Dispara um evento de cliente para o grupo / Triggers a client event for the group.
function framezero.Groups.TriggerEvent(eventName, src, ...)
    src = tonumber(src)
    if type(eventName) ~= "string" or not src then return false end
    local p = provider()
    if p and (call(p, "TriggerGroupEvent", eventName, src, ...)) then return true end
    local group = framezero.Groups.GetPlayerGroup(src)
    local members = group ~= nil and framezero.Groups.GetMembers(group) or { src }
    if #members == 0 then members = { src } end
    for _, member in ipairs(members) do
        TriggerClientEvent(eventName, member, ...)
    end
    return true
end

--- Atualiza o status de tarefas do grupo / Updates the group's job status list.
--- status = { { name = string, isDone = boolean, id = string }, ... }
function framezero.Groups.SetJobStatus(src, status)
    src = tonumber(src)
    if not src or type(status) ~= "table" then return false end
    local p = provider()
    if p and (call(p, "setJobStatus", src, status)) then return true end
    for _, entry in ipairs(status) do
        if not entry.isDone then
            framezero.API.Notify(src, "info", tostring(entry.name or ""), 5000)
            break
        end
    end
    return true
end
