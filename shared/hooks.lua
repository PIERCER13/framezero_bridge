--[[
    FRAMEZERO BRIDGE - HOOKS E COOLDOWN / HOOKS & COOLDOWN

    [PT] Sistema de hooks (before/after) e cooldown por chave, compartilhado entre cliente e servidor.
    [EN] Hooks (before/after) system and per-key cooldown, shared between client and server.
]]

framezero = framezero or {}
framezero.Hooks = framezero.Hooks or {}
framezero.Cooldown = framezero.Cooldown or {}

local hooks = {}

--- Registra um hook / Registers a hook callback for an action (e.g. "addMoney", "addItem").
function framezero.Hooks.Register(name, cb)
    if type(name) ~= "string" or type(cb) ~= "function" then return false end
    hooks[name] = hooks[name] or {}
    hooks[name][#hooks[name] + 1] = { cb = cb, res = GetInvokingResource() or framezero.Resource }
    return true
end

--- Dispara todos os hooks registrados / Runs all registered hooks. Returning false cancels the action.
function framezero.Hooks.Run(name, ...)
    local list = hooks[name]
    if not list then return true end
    for i = 1, #list do
        local ok, res = pcall(list[i].cb, ...)
        if not ok then
            framezero.Log("error", "Hook '%s': %s", tostring(name), tostring(res))
        elseif res == false then
            return false
        end
    end
    return true
end

AddEventHandler("onResourceStop", function(res)
    for _, list in pairs(hooks) do
        for i = #list, 1, -1 do
            if list[i].res == res then table.remove(list, i) end
        end
    end
end)

-- Cooldown simples por chave / Simple per-key cooldown helper
local cooldowns = {}

function framezero.Cooldown.Set(key, durationMs)
    cooldowns[key] = GetGameTimer() + math.max(0, tonumber(durationMs) or 0)
end

function framezero.Cooldown.GetRemaining(key)
    local exp = cooldowns[key]
    if not exp then return 0 end
    local rem = exp - GetGameTimer()
    if rem <= 0 then
        cooldowns[key] = nil
        return 0
    end
    return rem
end

function framezero.Cooldown.IsActive(key)
    return framezero.Cooldown.GetRemaining(key) > 0
end

function framezero.Cooldown.Clear(key)
    cooldowns[key] = nil
end
