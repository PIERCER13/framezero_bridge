--[[
    FRAMEZERO BRIDGE - PORTAS (SERVIDOR) / DOORLOCK (SERVER)

    [PT] Portas unificadas. Suporta ox_doorlock, qb-doorlock, nui-doorlock, cd_doorlock e doors_creator.
    [EN] Unified doorlock. Supports ox_doorlock, qb-doorlock, nui-doorlock, cd_doorlock and
         doors_creator.
]]

framezero = framezero or {}
framezero.Doorlock = framezero.Doorlock or {}

local function safe(fn)
    local ok, res = pcall(fn)
    return ok and res
end

function framezero.Doorlock.SetState(doorId, locked, options)
    options = type(options) == "table" and options or {}
    local state = (locked == true or locked == 1)

    -- 1. ox_doorlock
    if framezero.IsStarted("ox_doorlock") then
        local id = tonumber(doorId)
        if not id and type(doorId) == "string" and exports["ox_doorlock"].getDoorFromName then
            local d = exports["ox_doorlock"]:getDoorFromName(doorId)
            id = d and d.id
        end
        if id then
            TriggerEvent("ox_doorlock:setState", id, state and 1 or 0)
            return true
        end
    end

    -- 2. qb-doorlock
    if framezero.IsStarted("qb-doorlock") then
        TriggerEvent("qb-doorlock:server:updateState", doorId, state, false, false, options.playSound ~= false, false, false)
        return true
    end

    -- 3. nui-doorlock
    if framezero.IsStarted("nui-doorlock") then
        TriggerEvent("nui_doorlock:server:updateState", doorId, state, false, false, options.playSound ~= false)
        return true
    end

    -- 4. cd_doorlock
    if framezero.IsStarted("cd_doorlock") then
        TriggerClientEvent("cd_doorlock:SetDoorState_name", -1, state, doorId, options.location)
        return true
    end

    -- 5. doors_creator
    if framezero.IsStarted("doors_creator") then
        safe(function()
            exports["doors_creator"]:setDoorState(tonumber(doorId) or doorId, state and 1 or 0)
        end)
        return true
    end

    -- 6. rcore_doorlock
    if framezero.IsStarted("rcore_doorlock") then
        safe(function()
            exports["rcore_doorlock"]:setDoorState(doorId, state)
        end)
        return true
    end

    framezero.Log("warn", "Nenhum sistema de tranca suportado encontrado para a porta '%s'", tostring(doorId))
    return false
end

-- Evento vindo do cliente (fallback do client/doorlock). É entrada do jogador:
-- só atende quem tem um dos jobs de Config.DoorlockClientJobs (vazio = desligado),
-- com limite de chamadas e argumentos validados.
-- Event coming from the client (fallback of client/doorlock). It is player input:
-- it only serves those who have one of the jobs in Config.DoorlockClientJobs (empty = off),
-- with a call limit and validated arguments.
RegisterNetEvent("framezero_bridge:server:setDoorState", function(doorId, locked, options)
    local src = source
    if type(doorId) ~= "string" and type(doorId) ~= "number" then return end
    if type(doorId) == "string" and #doorId > 64 then return end
    if not framezero.RateLimit.Allow(src, "setDoorState", 5, 5000) then return end

    local jobs = Config.DoorlockClientJobs
    if type(jobs) ~= "table" or #jobs == 0 then return end
    local job = framezero.API and framezero.API.GetJob(src)
    local allowed = false
    for _, name in ipairs(jobs) do
        if job and job.name == name then allowed = true break end
    end
    if not allowed then
        framezero.Log("warn", "setDoorState negado para src %s (job sem permissão)", src)
        return
    end

    -- Só o que a bridge usa: o cliente não escolhe a posição do som/porta
    -- Only what the bridge uses: the client does not choose the position of the sound/door
    framezero.Doorlock.SetState(doorId, locked, { playSound = type(options) == "table" and options.playSound ~= false })
end)
