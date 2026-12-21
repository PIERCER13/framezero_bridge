--[[
    FRAMEZERO BRIDGE - NÚCLEO COMPARTILHADO / SHARED CORE

    [PT] Cria o objeto framezero, o registro de adaptadores, logs e utilitários básicos usados por
         cliente e servidor.
    [EN] Creates the framezero object, the adapter registry, logs and basic utilities used by both
         client and server.
]]
framezero = framezero or {}

framezero.Resource = GetCurrentResourceName()
framezero.Version  = GetResourceMetadata(framezero.Resource, "version", 0) or "0.0.0"
framezero.IsServer = IsDuplicityVersion()
framezero.Ready    = false
framezero.Adapters = { framework = {}, inventory = {}, vehicles = {}, notify = {}, target = {}, progress = {}, phone = {}, dispatch = {}, doorlock = {}, fuel = {}, appearance = {}, weather = {}, medical = {} }
framezero.Active   = {}
framezero.Custom = framezero.Custom or {}
framezero.Modules = framezero.Modules or {}
local loadedModules = {}

-- Comparação de versões semver (ex.: "1.8.0" >= "1.7.2")
-- Semver version comparison (e.g. "1.8.0" >= "1.7.2")
function framezero.CompareVersions(a, b)
    local function parse(v)
        local parts = {}
        for num in tostring(v or "0.0.0"):gmatch("%d+") do
            parts[#parts + 1] = tonumber(num) or 0
        end
        return parts
    end
    local pa, pb = parse(a), parse(b)
    for i = 1, math.max(#pa, #pb) do
        local na, nb = pa[i] or 0, pb[i] or 0
        if na ~= nb then return na < nb and -1 or 1 end
    end
    return 0
end

function framezero.RequireVersion(minVersion)
    if framezero.CompareVersions(framezero.Version, minVersion) < 0 then
        local inv = GetInvokingResource() or "unknown"
        local msg = ("framezero_bridge >= %s é exigida por '%s' (atual: %s)"):format(tostring(minVersion), inv, tostring(framezero.Version))
        framezero.Log("error", msg)
        error(msg, 2)
    end
    return true
end

-- Lazy loading de módulos opcionais
-- Lazy loading of optional modules
function framezero.RegisterModule(name, loader)
    if type(name) == "string" and type(loader) == "function" then
        framezero.Modules[name] = loader
    end
end

function framezero.Require(name)
    if loadedModules[name] ~= nil then return loadedModules[name] end
    local loader = framezero.Modules[name]
    if not loader then return nil end
    local ok, mod = pcall(loader)
    if not ok then
        framezero.Log("error", "Falha ao carregar módulo '%s': %s", tostring(name), tostring(mod))
        return nil
    end
    loadedModules[name] = mod
    return mod
end

-- Convars de override e blacklist por lado/módulo / Override and blacklist convars per side/module
-- Ex.: setr framezero_bridge:provider:client:notify:force ox_lib
--      setr framezero_bridge:provider:client:notify:disabled qbcore,esx
--      setr framezero_bridge:<resource>:debug true
function framezero.GetProviderOverride(side, kind)
    side = side or (framezero.IsServer and "server" or "client")
    local v = GetConvar(("framezero_bridge:provider:%s:%s:force"):format(side, kind), "")
    if v == "" then
        v = GetConvar(("framezero_bridge:provider:%s:force"):format(kind), "")
    end
    return v ~= "" and v or nil
end

function framezero.IsProviderDisabled(side, kind, name)
    if not name or name == "" then return false end
    side = side or (framezero.IsServer and "server" or "client")
    local raw = GetConvar(("framezero_bridge:provider:%s:%s:disabled"):format(side, kind), "")
    if raw == "" then
        raw = GetConvar(("framezero_bridge:provider:%s:disabled"):format(kind), "")
    end
    if raw == "" then return false end
    local low = tostring(name):lower()
    for entry in raw:gmatch("[^,%s]+") do
        if entry:lower() == low then return true end
    end
    return false
end

function framezero.IsDebugEnabled(resName)
    local res = resName or GetInvokingResource() or framezero.Resource
    local indiv = GetConvar(("framezero_bridge:%s:debug"):format(res), "")
    if indiv == "true" or indiv == "1" then return true end
    if indiv == "false" or indiv == "0" then return false end
    local glob = GetConvar("framezero_bridge:debug", "")
    if glob == "true" or glob == "1" then return true end
    if glob == "false" or glob == "0" then return false end
    return Config.Debug == true
end

-- Hot-reload de configurações (OnSettings) / Settings hot-reload (OnSettings)
local settingsListeners = {}

function framezero.OnSettings(keys, cb, opts)
    if type(cb) ~= "function" then return false end
    local list = type(keys) == "table" and keys or { keys }
    settingsListeners[#settingsListeners + 1] = {
        keys = list,
        cb = cb,
        res = GetInvokingResource() or framezero.Resource,
    }
    if opts and opts.immediate then
        pcall(cb, Config, Config)
    end
    return true
end

function framezero.SetSetting(key, value)
    if type(key) ~= "string" then return false end
    local oldVal = Config[key]
    local oldSnap = { [key] = oldVal }
    Config[key] = value
    for _, listener in ipairs(settingsListeners) do
        local match = false
        for _, k in ipairs(listener.keys) do
            if k == key or k == "*" then match = true break end
        end
        if match then
            pcall(listener.cb, Config, oldSnap)
        end
    end
    if framezero.IsServer then
        TriggerClientEvent("framezero_bridge:client:settingChanged", -1, key, value)
    end
    return true
end

if not framezero.IsServer then
    RegisterNetEvent("framezero_bridge:client:settingChanged", function(key, value)
        if type(key) ~= "string" then return end
        local oldSnap = { [key] = Config[key] }
        Config[key] = value
        for _, listener in ipairs(settingsListeners) do
            local match = false
            for _, k in ipairs(listener.keys) do
                if k == key or k == "*" then match = true break end
            end
            if match then
                pcall(listener.cb, Config, oldSnap)
            end
        end
    end)
end

AddEventHandler("onResourceStop", function(res)
    for i = #settingsListeners, 1, -1 do
        if settingsListeners[i].res == res then table.remove(settingsListeners, i) end
    end
end)

-- Idioma / Language
local function lang()
    return Locales[Config.Locale] or Locales["pt-br"]
end

function framezero.L(key, ...)
    local text = lang()[key] or (Locales["en"] and Locales["en"][key]) or key
    if select("#", ...) > 0 then return text:format(...) end
    return text
end

local TAG = "^3[framezero]^0 "
local LEVEL_COLOR = { info = "^2", warn = "^3", error = "^1", debug = "^5" }

function framezero.Log(level, message, ...)
    if level == "debug" and not framezero.IsDebugEnabled() then return end
    if select("#", ...) > 0 then message = message:format(...) end
    print(TAG .. (LEVEL_COLOR[level] or "") .. message .. "^0")
end

function framezero.Banner(lines)
    print("^3[framezero]^0 bridge by piercer")
    for _, line in ipairs(lines) do
        print("^3[framezero]^0 " .. line)
    end
end

function framezero.RegisterAdapter(kind, name, def)
    def.name = name
    def.priority = def.priority or 0
    framezero.Adapters[kind][name] = def
end

function framezero.IsStarted(resource)
    local state = GetResourceState(resource)
    return state == "started" or state == "starting"
end

function framezero.IsRealResource(resource)
    if type(resource) ~= "string" or resource == "" then return false end
    for i = 0, GetNumResources() - 1 do
        if GetResourceByFindIndex(i) == resource then return true end
    end
    return false
end

function framezero.IsRealStarted(resource, shadowProviders)
    if not framezero.IsStarted(resource) then return false end
    if framezero.IsRealResource(resource) then return true end
    if type(shadowProviders) == "string" then
        shadowProviders = { shadowProviders }
    end
    if type(shadowProviders) == "table" then
        for _, provider in ipairs(shadowProviders) do
            if resource ~= provider and framezero.IsStarted(provider) then
                return false
            end
        end
    end
    return true
end

function framezero.SafeCall(fn, fallback)
    local ok, res = pcall(fn)
    if ok and res ~= nil then return res end
    return fallback
end

-- Forçado no convar/config, ou o detectado com maior prioridade (respeitando blacklist).
-- Forced in the convar/config, or the detected one with the highest priority (respecting the blacklist).
function framezero.SelectAdapter(kind, forced)
    local list = framezero.Adapters[kind]
    if not list then return nil end
    local side = framezero.IsServer and "server" or "client"
    local convarForce = framezero.GetProviderOverride(side, kind)
    if convarForce then
        if convarForce == "none" then return nil end
        if not list[convarForce] then framezero.Log("error", framezero.L("adapter_unknown"), convarForce, kind) end
        return list[convarForce]
    end
    if forced and forced ~= "auto" then
        if forced == "none" then return nil end
        if not list[forced] then framezero.Log("error", framezero.L("adapter_unknown"), forced, kind) end
        return list[forced]
    end
    local best
    for name, def in pairs(list) do
        if not framezero.IsProviderDisabled(side, kind, name) then
            if def.detect and def.detect() and (not best or def.priority > best.priority) then
                best = def
            end
        end
    end
    return best
end

-- Chama um método do adaptador ativo, avisando uma única vez quando ele não existe.
-- Calls a method of the active adapter, warning only once when it does not exist.
local warned = {}
function framezero.Call(kind, method, ...)
    local adapter = framezero.Active[kind]
    local fn = adapter and adapter[method]
    if not fn then
        local key = kind .. "." .. method
        if not warned[key] then
            warned[key] = true
            framezero.Log("warn", framezero.L("not_supported"), method, adapter and adapter.name or kind)
        end
        return nil
    end
    framezero.Log("debug", "%s.%s → %s", kind, method, adapter.name)
    return fn(...)
end

local NOTIFY_ALIASES = {
    success = "success", sucesso = "success", verde = "success",
    error = "error", erro = "error", negado = "error", vermelho = "error",
    warning = "warning", warn = "warning", aviso = "warning", amarelo = "warning",
    info = "info", inform = "info", primary = "info", importante = "info", azul = "info",
}

function framezero.NotifyType(value)
    return NOTIFY_ALIASES[string.lower(tostring(value or "info"))] or "info"
end

function framezero.PositiveInt(value)
    local n = math.floor(tonumber(value) or 0)
    return n > 0 and n or nil
end

function framezero.Trim(text)
    return (tostring(text or ""):gsub("^%s*(.-)%s*$", "%1"))
end
