framezero = framezero or {}

framezero.Resource = GetCurrentResourceName()
framezero.Version  = GetResourceMetadata(framezero.Resource, "version", 0) or "0.0.0"
framezero.IsServer = IsDuplicityVersion()
framezero.Ready    = false
framezero.Adapters = { framework = {}, inventory = {}, vehicles = {}, notify = {}, target = {}, progress = {}, phone = {}, dispatch = {}, doorlock = {} }
framezero.Active   = {}
framezero.Custom = framezero.Custom or {}

-- Idioma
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
    if level == "debug" and not Config.Debug then return end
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

-- Forçado no config, ou o detectado com maior prioridade.
function framezero.SelectAdapter(kind, forced)
    local list = framezero.Adapters[kind]
    if forced and forced ~= "auto" then
        if not list[forced] then framezero.Log("error", framezero.L("adapter_unknown"), forced, kind) end
        return list[forced]
    end
    local best
    for _, def in pairs(list) do
        if def.detect and def.detect() and (not best or def.priority > best.priority) then
            best = def
        end
    end
    return best
end

-- Chama um método do adaptador ativo, avisando uma única vez quando ele não existe.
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
