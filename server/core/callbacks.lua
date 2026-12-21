--[[
    FRAMEZERO BRIDGE - CALLBACKS (SERVIDOR) / CALLBACKS (SERVER)

    [PT] Callbacks cliente/servidor da bridge. Tudo que chega do cliente é entrada do jogador: valide no
         handler.
    [EN] Bridge client/server callbacks. Everything that arrives from the client is player input:
         validate it in the handler.
]]
-- Servidor → cliente:  framezero.Callback.AwaitClient(src, nome, timeoutMs, ...)
-- Cliente → servidor:  framezero.Callback.Register(nome, function(src, ...) end)
-- Server → client:  framezero.Callback.AwaitClient(src, name, timeoutMs, ...)
-- Client → server:  framezero.Callback.Register(name, function(src, ...) end)
--
-- Tudo que chega do cliente é entrada do jogador: valide no handler.
-- Everything that comes from the client is player input: validate it in the handler.

framezero.Callback = {}

local EVT = framezero.Resource .. ":cb:"
local handlers = {}
local pending = {}
local counter = 0

-- Limite por jogador / Per-player limit
local hits = {}
local function limited(src)
    local now = os.time()
    local entry = hits[src]
    if not entry or entry.second ~= now then
        hits[src] = { second = now, count = 1 }
        return false
    end
    entry.count = entry.count + 1
    if entry.count == Config.CallbackRateLimit + 1 then framezero.Log("warn", framezero.L("rate_limited"), src) end
    return entry.count > Config.CallbackRateLimit
end

-- Cliente → servidor / Client → server
function framezero.Callback.Register(name, handler)
    handlers[name] = handler
end

RegisterNetEvent(EVT .. "request", function(requestId, name, ...)
    local src = source
    if type(requestId) ~= "string" or type(name) ~= "string" then return end

    -- O limite vale para qualquer pedido, inclusive nome inexistente (senão dá para inundar o servidor)
    -- The limit applies to any request, including a nonexistent name (otherwise the server can be flooded)
    if limited(src) then return end
    local handler = handlers[name]
    if not handler then
        TriggerClientEvent(EVT .. "response", src, requestId, nil)
        return
    end

    local ok, a, b, c, d, e = pcall(handler, src, ...)
    if not ok then
        framezero.Log("error", "callback '%s': %s", name, tostring(a))
        a, b, c, d, e = nil, nil, nil, nil, nil
    end
    TriggerClientEvent(EVT .. "response", src, requestId, a, b, c, d, e)
end)

-- Servidor → cliente / Server → client
function framezero.Callback.AwaitClient(src, name, timeoutMs, ...)
    counter = counter + 1
    local requestId = ("%d:%d"):format(src, counter)
    local p = promise.new()
    pending[requestId] = { promise = p, source = src }

    TriggerClientEvent(EVT .. "client", src, requestId, name, ...)

    if timeoutMs and timeoutMs > 0 then
        SetTimeout(timeoutMs, function()
            local entry = pending[requestId]
            if entry then
                pending[requestId] = nil
                entry.promise:resolve(nil)
            end
        end)
    end

    -- A promise guarda um valor só: a resposta inteira (vários retornos) vai empacotada
    -- A promise holds a single value: the whole answer (several returns) is packed together
    local packed = Citizen.Await(p)
    if type(packed) ~= "table" then return nil end
    return table.unpack(packed, 1, packed.n)
end

RegisterNetEvent(EVT .. "client:response", function(requestId, ...)
    local entry = pending[requestId]
    -- Só aceita a resposta do mesmo jogador que recebeu o pedido
    -- Only accepts the answer from the same player who received the request
    if not entry or entry.source ~= source then return end
    pending[requestId] = nil
    entry.promise:resolve(table.pack(...))
end)

AddEventHandler("playerDropped", function()
    local src = source
    hits[src] = nil
    for requestId, entry in pairs(pending) do
        if entry.source == src then
            pending[requestId] = nil
            entry.promise:resolve(nil)
        end
    end
end)
