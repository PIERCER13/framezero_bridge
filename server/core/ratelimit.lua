--[[
    FRAMEZERO BRIDGE - LIMITADOR DE TAXA / RATE LIMITER

    [PT] Janela deslizante para eventos de rede e ações sensíveis.
    [EN] Sliding window for network events and sensitive actions.
]]
-- Limitador simples (janela deslizante) para eventos de rede e ações sensíveis.
-- Uso: if not framezero.RateLimit.Allow(src, "meuEvento", 5, 10000) then return end
--      (máx. 5 chamadas a cada 10 s por jogador/chave)

framezero = framezero or {}
framezero.RateLimit = framezero.RateLimit or {}

local buckets = {}

function framezero.RateLimit.Allow(src, key, limit, windowMs)
    limit = math.max(1, math.floor(tonumber(limit) or 5))
    windowMs = math.max(100, math.floor(tonumber(windowMs) or 1000))
    local id = tostring(src) .. ":" .. tostring(key)
    local now = GetGameTimer()
    local list = buckets[id]
    if not list then
        list = {}
        buckets[id] = list
    end
    -- descarta o que saiu da janela / drops what left the window
    local first = 1
    while list[first] and now - list[first] >= windowMs do first = first + 1 end
    if first > 1 then
        local kept = {}
        for i = first, #list do kept[#kept + 1] = list[i] end
        list = kept
        buckets[id] = list
    end
    if #list >= limit then return false end
    list[#list + 1] = now
    return true
end

AddEventHandler("playerDropped", function()
    local prefix = tostring(source) .. ":"
    for id in pairs(buckets) do
        if id:sub(1, #prefix) == prefix then buckets[id] = nil end
    end
end)
