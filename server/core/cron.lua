--[[
    FRAMEZERO BRIDGE - AGENDADOR CRON / CRON SCHEDULER

    [PT] Agendador simples no servidor: Every (a cada N segundos) e At (todo dia em HH:MM).
    [EN] Simple server-side scheduler: Every (each N seconds) and At (daily at HH:MM).
]]

framezero = framezero or {}
framezero.Cron = framezero.Cron or {}

local tasks = {}
local nextId = 0

--- Executa a cada N segundos / Runs a callback every N seconds.
function framezero.Cron.Every(seconds, cb)
    seconds = math.max(1, math.floor(tonumber(seconds) or 60))
    if type(cb) ~= "function" then return nil end
    nextId = nextId + 1
    local id = nextId
    tasks[id] = {
        kind = "interval",
        interval = seconds,
        lastRun = os.time(),
        cb = cb,
        res = GetInvokingResource() or framezero.Resource,
    }
    return id
end

--- Executa todo dia em HH:MM / Runs daily at HH:MM (server local time).
function framezero.Cron.At(hour, minute, cb)
    hour = math.max(0, math.min(23, math.floor(tonumber(hour) or 0)))
    minute = math.max(0, math.min(59, math.floor(tonumber(minute) or 0)))
    if type(cb) ~= "function" then return nil end
    nextId = nextId + 1
    local id = nextId
    tasks[id] = {
        kind = "daily",
        hour = hour,
        minute = minute,
        lastDay = -1,
        cb = cb,
        res = GetInvokingResource() or framezero.Resource,
    }
    return id
end

function framezero.Cron.Cancel(id)
    if id and tasks[id] then
        tasks[id] = nil
        return true
    end
    return false
end

CreateThread(function()
    while true do
        local now = os.time()
        local dt = os.date("*t", now)
        for id, t in pairs(tasks) do
            if t.kind == "interval" and (now - t.lastRun) >= t.interval then
                t.lastRun = now
                local ok, err = pcall(t.cb)
                if not ok then framezero.Log("error", "Cron #%s: %s", tostring(id), tostring(err)) end
            elseif t.kind == "daily" and dt.hour == t.hour and dt.min == t.minute and t.lastDay ~= dt.yday then
                t.lastDay = dt.yday
                local ok, err = pcall(t.cb)
                if not ok then framezero.Log("error", "Cron #%s: %s", tostring(id), tostring(err)) end
            end
        end
        Wait(1000)
    end
end)

AddEventHandler("onResourceStop", function(res)
    for id, t in pairs(tasks) do
        if t.res == res then tasks[id] = nil end
    end
end)
