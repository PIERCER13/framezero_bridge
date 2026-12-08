-- Registro centralizado de apps customizados para sd-computers (server-side).
-- Uso via import.lua:
--   framezero.IsComputerStarted()
--   framezero.RegisterComputerApp(spec)
--   framezero.UnregisterComputerApp(appId)
--   framezero.SendComputerAppMessage(target, appId, action, data)

framezero.ComputerApps = framezero.ComputerApps or {}

local ComputerApps = framezero.ComputerApps
local COMPUTER_RESOURCES = { "framezero_computer", "sd-computers" }
local function activeComputerResource()
    for _, res in ipairs(COMPUTER_RESOURCES) do
        if GetResourceState(res) == "started" then return res end
    end
    return nil
end
local registeredByResource = {}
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
    if not targetRes then return false, "framezero_computer / sd-computers not started" end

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

AddEventHandler("onResourceStart", function(startedRes)
    if startedRes ~= "framezero_computer" and startedRes ~= "sd-computers" then return end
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
