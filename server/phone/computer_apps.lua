-- Registro centralizado de apps customizados para framezero_computer (server-side).
-- Uso via import.lua:
--   framezero.IsComputerStarted()
--   framezero.RegisterComputerApp(spec)
--   framezero.UnregisterComputerApp(appId)
--   framezero.SendComputerAppMessage(target, appId, action, data)

framezero.ComputerApps = framezero.ComputerApps or {}

local ComputerApps = framezero.ComputerApps
local registeredByResource = {}
local extraBackends = {}

function ComputerApps.RegisterBackend(resName)
    if type(resName) ~= "string" or resName == "" then return end
    for _, existing in ipairs(extraBackends) do
        if existing == resName then return end
    end
    extraBackends[#extraBackends + 1] = resName
end

local function isSupportedComputerResource(res)
    if res == "framezero_computer" then return true end
    for _, extra in ipairs(extraBackends) do
        if res == extra then return true end
    end
    return false
end

local function activeComputerResource()
    local setting = Config.Computer
    if setting == "none" then return nil end
    if setting and setting ~= "auto" then
        return GetResourceState(setting) == "started" and setting or nil
    end
    if GetResourceState("framezero_computer") == "started" then return "framezero_computer" end
    for _, extra in ipairs(extraBackends) do
        if GetResourceState(extra) == "started" then return extra end
    end
    return nil
end

function ComputerApps.ActiveResource()
    return activeComputerResource()
end
local RESERVED_IDS = { hack = true, mines = true, solitaire = true, snake = true, system = true, any = true }

local function trimLeadingSlash(path)
    return tostring(path or ""):gsub("^/+", "")
end

local function sanitizeId(rawId)
    local s = tostring(rawId or ""):lower():gsub("[^a-z0-9_%-]", "_"):gsub("^[^a-z0-9]+", "")
    if s == "" then return nil end
    if #s > 48 then s = s:sub(1, 48) end
    if RESERVED_IDS[s] then s = "fz_" .. s end
    return s
end

local function buildDef(appResource, spec)
    local id = sanitizeId(spec.id)
    if not id or not spec.name then return nil, "invalid id or name" end

    local uiPath = trimLeadingSlash(spec.uiPath or spec.ui or "ui/index.html")
    local uiUrl = (spec.nuiUrl and spec.nuiUrl ~= "")
        and spec.nuiUrl
        or ("https://cfx-nui-%s/%s"):format(appResource, uiPath)

    local iconUrl
    if spec.iconUrl and spec.iconUrl ~= "" then
        iconUrl = spec.iconUrl
    else
        local iconPath = trimLeadingSlash(spec.iconPath or "ui/icon.svg")
        iconUrl = ("https://cfx-nui-%s/%s"):format(appResource, iconPath)
    end

    local landscape = spec.landscape == true
    local w = tonumber(spec.width) or (landscape and 960 or 440)
    local h = tonumber(spec.height) or (landscape and 640 or 760)

    return {
        id          = id,
        label       = tostring(spec.name),
        ui          = uiUrl,
        icon        = iconUrl,
        description = tostring(spec.description or spec.name),
        developer   = tostring(spec.developer or "FrameZero Development"),
        size        = { w = w, h = h },
        desktop     = spec.desktop ~= false,
        pinned      = spec.pinned == true,
        resizable   = spec.resizable ~= false,
        groups      = spec.groups,
        items       = spec.items,
        onOpen      = spec.onOpen,
        onClose     = spec.onClose,
        endpoints   = spec.endpoints,
    }
end

function ComputerApps.IsStarted()
    return activeComputerResource() ~= nil
end

function ComputerApps.Register(spec)
    if type(spec) ~= "table" then return false, "invalid spec" end
    local targetRes = activeComputerResource()
    if not targetRes then return false, "no supported computer resource started" end

    local appResource = spec.resource or GetInvokingResource() or GetCurrentResourceName()
    local def, buildErr = buildDef(appResource, spec)
    if not def then return false, buildErr end

    local ok, added, err = pcall(function()
        return exports[targetRes]:AddCustomApp(def)
    end)

    if ok and added then
        registeredByResource[appResource] = {
            id   = def.id,
            spec = spec,
        }
        return true
    end
    return false, (ok and err or added)
end

function ComputerApps.Unregister(appId, appResource)
    appResource = appResource or GetInvokingResource() or GetCurrentResourceName()
    local entry = registeredByResource[appResource]
    local id = sanitizeId(appId) or (entry and entry.id)

    local targetRes = activeComputerResource()
    if targetRes and id then
        pcall(function()
            exports[targetRes]:RemoveCustomApp(id)
        end)
    end
    registeredByResource[appResource] = nil
    return true
end

function ComputerApps.SendMessage(target, appId, action, data)
    local targetRes = activeComputerResource()
    if not targetRes then return false end
    local id = sanitizeId(appId)
    if not id or type(action) ~= "string" or action == "" then return false end
    local ok, sent = pcall(function()
        return exports[targetRes]:SendAppMessage(target or -1, id, action, data)
    end)
    return ok and sent == true
end

function ComputerApps.Notify(target, appId, data)
    local targetRes = activeComputerResource()
    if not targetRes then return false end
    local id = sanitizeId(appId)
    if not id or type(data) ~= "table" then return false end
    local e = exports[targetRes]
    if not e.NotifyApp then return false end
    local title = tostring(data.title or data.app or "FrameZero")
    local body = data.body or data.message or data.content
    local ok, sent = pcall(function()
        return e:NotifyApp(target or -1, id, {
            title = title,
            body  = type(body) == "string" and body or nil,
            data  = data.data,
        })
    end)
    return ok and sent == true
end

function ComputerApps.SetBadge(target, appId, count)
    local targetRes = activeComputerResource()
    if not targetRes then return false end
    local id = sanitizeId(appId)
    if not id then return false end
    local e = exports[targetRes]
    if not e.SetAppBadge then return false end
    local ok, res = pcall(function()
        return e:SetAppBadge(target or -1, id, tonumber(count) or 0)
    end)
    return ok and res ~= false
end

function ComputerApps.OpenApp(src, appId, props)
    local targetRes = activeComputerResource()
    if not targetRes or not src then return false end
    local id = sanitizeId(appId)
    if not id then return false end
    local e = exports[targetRes]
    if not e.OpenApp then return false end
    local ok, res = pcall(function()
        return e:OpenApp(tonumber(src) or src, id, props)
    end)
    return ok and res == true
end

function ComputerApps.CloseApp(src, appId)
    local targetRes = activeComputerResource()
    if not targetRes or not src then return false end
    local id = sanitizeId(appId)
    if not id then return false end
    local e = exports[targetRes]
    if not e.CloseApp then return false end
    local ok, res = pcall(function()
        return e:CloseApp(tonumber(src) or src, id)
    end)
    return ok and res == true
end

function ComputerApps.OpenComputer(src, computerId, opts)
    local targetRes = activeComputerResource()
    if not targetRes or not src then return false end
    local e = exports[targetRes]
    if not e.OpenComputer then return false end
    local ok, res = pcall(function()
        return e:OpenComputer(tonumber(src) or src, computerId, opts)
    end)
    return ok and res ~= false
end

function ComputerApps.CloseComputer(target, message)
    local targetRes = activeComputerResource()
    if not targetRes then return false end
    local e = exports[targetRes]
    if not e.CloseComputer then return false end
    local ok, res = pcall(function()
        return e:CloseComputer(target or -1, message)
    end)
    return ok and res ~= false
end

function ComputerApps.GetSession(src)
    local targetRes = activeComputerResource()
    if not targetRes or not src then return nil end
    local e = exports[targetRes]
    if not e.GetComputerSession then return nil end
    local ok, sess = pcall(function()
        return e:GetComputerSession(tonumber(src) or src)
    end)
    return ok and sess or nil
end

function ComputerApps.GetComputers()
    local targetRes = activeComputerResource()
    if not targetRes then return {} end
    local e = exports[targetRes]
    if not e.GetComputers then return {} end
    local ok, list = pcall(function()
        return e:GetComputers()
    end)
    return (ok and type(list) == "table") and list or {}
end

function ComputerApps.SendMail(mailData)
    local targetRes = activeComputerResource()
    if not targetRes or type(mailData) ~= "table" then return false end
    local e = exports[targetRes]
    if not e.SendMail then return false end
    local ok, res = pcall(function()
        return e:SendMail(mailData)
    end)
    return ok and res ~= false
end

AddEventHandler("onResourceStart", function(startedRes)
    if not isSupportedComputerResource(startedRes) then return end
    SetTimeout(1200, function()
        local targetRes = activeComputerResource()
        if not targetRes then return end
        for appResource, entry in pairs(registeredByResource) do
            if GetResourceState(appResource) == "started" then
                local def = buildDef(appResource, entry.spec)
                if def then
                    pcall(function()
                        exports[targetRes]:AddCustomApp(def)
                    end)
                end
            end
        end
    end)
end)

AddEventHandler("onResourceStop", function(stoppedRes)
    if registeredByResource[stoppedRes] then
        ComputerApps.Unregister(nil, stoppedRes)
    end
end)
