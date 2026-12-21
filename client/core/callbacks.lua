--[[
    FRAMEZERO BRIDGE - CALLBACKS (CLIENTE) / CALLBACKS (CLIENT)

    [PT] Callbacks cliente/servidor da bridge: Await e Register nos dois sentidos.
    [EN] Bridge client/server callbacks: Await and Register in both directions.
]]
-- Cliente → servidor:  framezero.Callback.Await(nome, timeoutMs, ...)
-- Servidor → cliente:  framezero.Callback.Register(nome, function(...) end)
-- Client → server:  framezero.Callback.Await(name, timeoutMs, ...)
-- Server → client:  framezero.Callback.Register(name, function(...) end)
framezero.Callback = {}

local EVT = framezero.Resource .. ":cb:"
local handlers = {}
local pending = {}
local counter = 0

-- Cliente → servidor / Client → server
function framezero.Callback.Await(name, timeoutMs, ...)
    -- Compatibilidade: aceita tanto (name, timeoutMs, ...) quanto (name, cbFn, ...)
    -- Compatibility: accepts both (name, timeoutMs, ...) and (name, cbFn, ...)
    local tType = type(timeoutMs)
    if tType == "function" or (tType == "table" and (rawget(timeoutMs, "__cfx_functionReference") ~= nil or (getmetatable(timeoutMs) and getmetatable(timeoutMs).__call))) then
        local cbFn = timeoutMs
        local args = table.pack(...)
        CreateThread(function()
            local res = table.pack(framezero.Callback.Await(name, 15000, table.unpack(args, 1, args.n)))
            pcall(cbFn, table.unpack(res, 1, res.n))
        end)
        return
    end

    local ms = tonumber(timeoutMs) or 15000
    counter = counter + 1
    local requestId = ("c%d:%d"):format(counter, GetGameTimer())
    local p = promise.new()
    pending[requestId] = p

    TriggerServerEvent(EVT .. "request", requestId, name, ...)

    SetTimeout(ms, function()
        if pending[requestId] then
            pending[requestId] = nil
            p:resolve(nil)
        end
    end)

    -- A promise guarda um valor só: a resposta inteira (vários retornos) vai empacotada
    -- A promise holds a single value: the whole answer (several returns) is packed together
    local packed = Citizen.Await(p)
    if type(packed) ~= "table" then return nil end
    return table.unpack(packed, 1, packed.n)
end

RegisterNetEvent(EVT .. "response", function(requestId, ...)
    local p = pending[requestId]
    if not p then return end
    pending[requestId] = nil
    p:resolve(table.pack(...))
end)

-- Servidor → cliente
-- O handler pode responder na hora (return) ou depois, com respond(...).
-- Server → client
-- The handler can answer right away (return) or later, with respond(...).

function framezero.Callback.Register(name, handler)
    handlers[name] = handler
end

RegisterNetEvent(EVT .. "client", function(requestId, name, ...)
    local handler = handlers[name]
    local answered = false
    local function respond(...)
        if answered then return end
        answered = true
        TriggerServerEvent(EVT .. "client:response", requestId, ...)
    end

    if not handler then return respond(nil) end
    local results = table.pack(pcall(handler, respond, ...))
    if not results[1] then
        framezero.Log("error", "callback '%s': %s", name, tostring(results[2]))
        return respond(nil)
    end
    if results.n > 1 and results[2] ~= nil then respond(table.unpack(results, 2, results.n)) end
end)
