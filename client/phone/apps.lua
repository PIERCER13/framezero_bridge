--[[
    FRAMEZERO BRIDGE - APPS DE CELULAR (CLIENTE) / PHONE APPS (CLIENT)

    [PT] Registro centralizado de apps customizados nos celulares e tablets suportados.
    [EN] Centralized registry of custom apps on the supported phones and tablets.
]]
-- Registro centralizado de apps customizados nos celulares/tablets do FiveM.
-- Central registry of custom apps on FiveM phones/tablets.
--
-- Celulares já configurados: framezero_smartphone · framezero_tablet · lb-phone · lb-tablet · smartphone (Jester)
--                            yseries · gksphone · qs-smartphone / qs-smartphone-pro
--                            gfx-phone · suty-phone · sky_phone · oph3z-phone · sd-phone · sd-tablet
-- Sem API de app custom no lado do cliente: sd-computers, Pulse (resource phone), aw_phone (registram só no servidor;
-- para computadores use RegisterComputerApp no servidor), piotreq_phone, JPR, CodeM mPhone, Apex, OXLYN → use RegisterPhoneAdapter.
-- Qualquer outro celular entra por framezero.RegisterPhoneAdapter (ver custom/client.lua).
--
-- Uso via import.lua:
--   framezero.RegisterPhoneApp("auto", spec)        registra o app em todos os celulares em uso
--   framezero.RegisterPhoneApp(adapterName, spec)   registra só em um celular
--   framezero.UnregisterPhoneApp(adapterName, appId)
--   framezero.SendPhoneAppMessage(appId, payload)
--   framezero.IsPhoneStarted(adapterName)           "auto" = qualquer celular iniciado
--   framezero.GetStartedPhones()                    lista dos celulares iniciados
--   framezero.PhoneAppNotify(appId, title, text)    banner de notificação do app no celular
--   framezero.RegisterPhoneAdapter(name, def)       ensina um celular novo ao bridge
-- Usage through import.lua:
--   framezero.RegisterPhoneApp("auto", spec)        registers the app on every phone in use
--   framezero.RegisterPhoneApp(adapterName, spec)   registers on one phone only
--   framezero.GetStartedPhones()                    list of started phones
--   framezero.PhoneAppNotify(appId, title, text)    app notification banner on the phone
--   framezero.RegisterPhoneAdapter(name, def)       teaches a new phone to the bridge
--
-- spec.onRegistered(phone, phoneResource) é chamado a cada registro bem-sucedido, inclusive
-- quando o celular reinicia (útil para reenviar a configuração ao app).
-- spec.onRegistered(phone, phoneResource) is called on every successful registration, including
-- when the phone restarts (useful to resend the configuration to the app).

framezero.PhoneApps = framezero.PhoneApps or {}

local PhoneApps = framezero.PhoneApps
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local iconCache = {}

local ADAPTERS = {}              -- nome -> definição do celular / name -> phone definition
local ADAPTER_ORDER = {}         -- ordem em que os celulares foram cadastrados / order in which the phones were registered
local registeredByResource = {}  -- resource do app -> { [celular] = { [appId] = { id, spec, targetRes } } } / app resource -> { [phone] = { [appId] = { id, spec, targetRes } } }
local autoApps = {}              -- resource do app -> { [appId] = spec } registradas com "auto" / app resource -> { [appId] = spec } registered with "auto"
local keepAliveStarted = {}

local function resolveStartedResource(adapterName, realOnly)
    local def = ADAPTERS[adapterName]
    local candidates = def and def.resources or { adapterName }
    for _, res in ipairs(candidates) do
        if realOnly and def and def.shadowProviders then
            if framezero.IsRealStarted(res, def.shadowProviders) then
                return res
            end
        elseif GetResourceState(res) == "started" then
            return res
        end
    end
    return nil
end

local function base64Encode(data)
    local out = {}
    local len = #data
    for i = 1, len, 3 do
        local a = data:byte(i)
        local b = i + 1 <= len and data:byte(i + 1) or 0
        local c = i + 2 <= len and data:byte(i + 2) or 0
        local n = a * 65536 + b * 256 + c

        local c1 = math.floor(n / 262144) % 64 + 1
        local c2 = math.floor(n / 4096) % 64 + 1
        local c3 = math.floor(n / 64) % 64 + 1
        local c4 = n % 64 + 1

        out[#out + 1] = B64:sub(c1, c1)
        out[#out + 1] = B64:sub(c2, c2)
        out[#out + 1] = (i + 1 <= len) and B64:sub(c3, c3) or "="
        out[#out + 1] = (i + 2 <= len) and B64:sub(c4, c4) or "="
    end
    return table.concat(out)
end

local function embeddedIcon(appResource, iconPath)
    if not appResource or not iconPath or iconPath == "" then return nil end
    local cacheKey = appResource .. "::" .. iconPath
    if iconCache[cacheKey] then return iconCache[cacheKey] end

    local raw = LoadResourceFile(appResource, iconPath)
    if not raw or raw == "" then return nil end

    local ext = (iconPath:match("%.([^%.]+)$") or ""):lower()
    local uri
    if ext == "svg" then
        local svg = raw:gsub("%s+", " ")
        uri = "data:image/svg+xml;charset=utf-8," .. svg:gsub("[^%w%-%._~ ]", function(c)
            return ("%%%02X"):format(c:byte())
        end):gsub(" ", "%%20")
    elseif ext == "png" then
        uri = "data:image/png;base64," .. base64Encode(raw)
    elseif ext == "webp" then
        uri = "data:image/webp;base64," .. base64Encode(raw)
    else
        uri = "data:image/jpeg;base64," .. base64Encode(raw)
    end

    iconCache[cacheKey] = uri
    return uri
end

local function trimLeadingSlash(path)
    return tostring(path or ""):gsub("^/+", "")
end

local function appendHostQuery(url, appResource, spec, hostTag)
    if not spec or not spec.passHostParams or not hostTag or hostTag == "" then
        return url
    end
    if url:find("host=", 1, true) then
        return url
    end
    local sep = url:find("?", 1, true) and "&" or "?"
    return ("%s%shost=%s&app=%s&res=%s"):format(url, sep, hostTag, tostring(spec.id or ""), tostring(appResource or ""))
end

local function resolveNuiUrl(appResource, spec, hostTag)
    if spec.nuiUrl and spec.nuiUrl ~= "" then
        return appendHostQuery(spec.nuiUrl, appResource, spec, hostTag)
    end
    local uiPath = trimLeadingSlash(spec.uiPath or spec.ui or "ui/index.html")
    local base = ("https://cfx-nui-%s/%s"):format(appResource, uiPath)
    return appendHostQuery(base, appResource, spec, hostTag)
end

local function resolveIconUrl(appResource, spec)
    if spec.iconUrl and spec.iconUrl ~= "" then return spec.iconUrl end
    local iconPath = trimLeadingSlash(spec.iconPath or "ui/icon.svg")
    return ("https://cfx-nui-%s/%s"):format(appResource, iconPath)
end

local function registerLbFamily(targetRes, appResource, spec)
    local uiPath = trimLeadingSlash(spec.uiPath or spec.ui or "ui/index.html")
    local uiVal = targetRes == "lb-tablet"
        and resolveNuiUrl(appResource, spec, targetRes)
        or appendHostQuery(("%s/%s"):format(appResource, uiPath), appResource, spec, targetRes)

    local payload = {
        identifier  = spec.id,
        name        = spec.name,
        description = spec.description or spec.name,
        developer   = spec.developer or "FrameZero Development",
        defaultApp  = spec.defaultApp ~= false,
        game        = spec.game == true,
        landscape   = spec.landscape == true,
        size        = spec.size or 4200,
        price       = spec.price or 0,
        fixBlur     = spec.fixBlur ~= false,
        keepOpen    = spec.keepOpen == true,
        ui          = uiVal,
        icon        = resolveIconUrl(appResource, spec),
        images      = spec.images,
        onOpen      = spec.onOpen,
        onClose     = spec.onClose,
    }

    local ok, added, err = pcall(function()
        return exports[targetRes]:AddCustomApp(payload)
    end)

    if ok and (added or err == "App already exists") then
        return true
    end
    return false, (ok and err or added)
end

local function unregisterLbFamily(targetRes, appId)
    pcall(function()
        exports[targetRes]:RemoveCustomApp(appId)
    end)
end

local function registerSmartphone(appResource, spec)
    local icon = (spec.iconUrl and spec.iconUrl ~= "" and spec.iconUrl)
        or embeddedIcon(appResource, trimLeadingSlash(spec.iconPath or "ui/icon.svg"))
    TriggerEvent("smartphone:pusher", "CREATE_APP", {
        id   = spec.id,
        name = spec.name,
        icon = icon,
        url  = resolveNuiUrl(appResource, spec, "smartphone"),
    })
    return true
end

local function unregisterSmartphone(appId)
    TriggerEvent("smartphone:pusher", "DELETE_APP", appId)
end

local function registerYSeries(targetRes, appResource, spec)
    local iconUrl = resolveIconUrl(appResource, spec)
    local payload = {
        key         = spec.id,
        name        = spec.name,
        description = spec.description or spec.name,
        defaultApp  = spec.defaultApp ~= false,
        ui          = resolveNuiUrl(appResource, spec, "yseries"),
        icon        = {
            yos      = iconUrl,
            humanoid = iconUrl,
        },
        allowedJobs  = spec.allowedJobs or spec.job,
        disabledJobs = spec.disabledJobs,
    }

    local ok, res, err = pcall(function()
        return exports[targetRes]:AddCustomApp(payload)
    end)
    if ok and res ~= false then return true end
    return false, (ok and err or res)
end

local function unregisterYSeries(targetRes, appId)
    pcall(function()
        exports[targetRes]:RemoveCustomApp(appId)
    end)
end

local function registerGksPhone(targetRes, appResource, spec)
    local nuiUrl = resolveNuiUrl(appResource, spec, "gks")
    local iconUrl = resolveIconUrl(appResource, spec)
    local sizeKb = tonumber(spec.size) or 4200
    local isDefault = spec.defaultApp ~= false

    local payload = {
        name        = spec.id,
        labelLangs  = { en = spec.name, pt = spec.name },
        appurl      = nuiUrl,
        link        = nuiUrl,
        icons       = iconUrl,
        icon        = iconUrl,
        description = spec.description or spec.name,
        developer   = spec.developer or "FrameZero Development",
        category    = spec.category or (spec.game and "Games" or "General"),
        size        = ("%dKB"):format(sizeKb),
        price       = spec.price or 0,
        show        = true,
        defaultApp  = isDefault,
        startapp    = isDefault,
        onOpen      = spec.onOpen,
        onClose     = spec.onClose,
    }

    local ok, res, err = pcall(function()
        return exports[targetRes]:AddCustomApp(payload)
    end)
    if ok and res ~= false then return true end
    return false, (ok and err or res)
end

local function unregisterGksPhone(targetRes, appId)
    pcall(function()
        if exports[targetRes].RemoveCustomApp then
            exports[targetRes]:RemoveCustomApp(appId)
        end
    end)
end

local function registerQuasar(targetRes, appResource, spec)
    local nuiUrl = resolveNuiUrl(appResource, spec, "qs-smartphone")
    local iconUrl = resolveIconUrl(appResource, spec)
    local sizeKb = tonumber(spec.size) or 4200
    local isDefault = spec.defaultApp ~= false

    local payload = {
        id           = spec.id,
        label        = spec.name,
        name         = spec.name,
        icon         = iconUrl,
        category     = spec.category or (spec.game and "Games" or "Utilities"),
        creator      = spec.developer or "FrameZero Development",
        description  = spec.description or spec.name,
        appStoreOnly = not isDefault,
        price        = spec.price or 0,
        sizeMb       = math.max(1, math.ceil(sizeKb / 1024)),
        ui           = nuiUrl,
        iframe       = { url = nuiUrl },
        custom       = {
            enabled = true,
            bridge  = {
                enabled        = true,
                allowedOrigins = { ("https://cfx-nui-%s"):format(appResource) },
            },
        },
    }

    local ok, added, err = pcall(function()
        if exports[targetRes].addCustomApp then
            return exports[targetRes]:addCustomApp(payload)
        end
        return exports[targetRes]:AddCustomApp(payload)
    end)

    if ok and (added ~= false or err == "App already exists") then
        return true
    end
    return false, (ok and err or added)
end

local function unregisterQuasar(targetRes, appId)
    pcall(function()
        if exports[targetRes].removeCustomApp then
            exports[targetRes]:removeCustomApp(appId)
        elseif exports[targetRes].RemoveCustomApp then
            exports[targetRes]:RemoveCustomApp(appId)
        end
    end)
end

local function registerFzPhone(targetRes, appResource, spec)
    local background = spec.background or spec.colors or (type(spec.iconColors) == "table" and spec.iconColors.background) or nil
    local accent = spec.accent or (type(spec.iconColors) == "table" and spec.iconColors.accent) or nil
    local payload = {
        identifier             = spec.id,
        resource               = appResource,
        name                   = spec.name,
        subtitle               = spec.subtitle,
        description            = spec.description or spec.name,
        developer              = spec.developer or "FrameZero Development",
        category               = spec.category or (spec.game and "Games" or "Utilities"),
        version                = spec.version,
        whatsNew               = spec.whatsNew,
        age                    = spec.age or spec.ageRating,
        ageRating              = spec.ageRating or spec.age,
        rating                 = spec.rating,
        parentApp              = spec.parentApp or spec.parent,
        accent                 = accent,
        background             = background,
        colors                 = spec.colors or background,
        iconColors             = spec.iconColors or (background and { background = background, accent = accent } or nil),
        iconGlyph              = spec.iconGlyph or spec.glyph,
        notifications          = spec.notifications or spec.notificationCategories,
        notificationCategories = spec.notificationCategories or spec.notifications,
        defaultApp             = spec.defaultApp ~= false,
        game                   = spec.game == true,
        landscape              = spec.landscape == true,
        size                   = spec.size or 4200,
        price                  = spec.price or 0,
        fixBlur                = spec.fixBlur ~= false,
        keepOpen               = spec.keepOpen == true,
        ui                     = resolveNuiUrl(appResource, spec, targetRes),
        icon                   = resolveIconUrl(appResource, spec),
        wifi                   = spec.wifi,
        devices                = spec.devices,
        job                    = spec.job or spec.allowedJobs,
        requires               = spec.requires,
        uninstallOnJobLoss     = spec.uninstallOnJobLoss,
        widgets                = spec.widgets,
        lockscreenWidgets      = spec.lockscreenWidgets,
        images                 = spec.images,
        onOpen                 = spec.onOpen,
        onClose                = spec.onClose,
        onUse                  = spec.onUse,
        onDelete               = spec.onDelete,
    }

    local ok, added, err = pcall(function()
        return exports[targetRes]:addCustomApp(payload)
    end)

    if ok and added then
        return true
    end
    if ok and type(err) == "string" and err:find("already registered", 1, true) then
        return true
    end
    return false, (ok and err or added)
end

local function unregisterFzPhone(targetRes, appId)
    pcall(function()
        exports[targetRes]:removeCustomApp(appId)
    end)
end

-- Celulares portados pela documentação oficial (não testados em servidor: ver README da bridge).
-- Phones ported from the official documentation (not tested on a server: see the bridge README).
local function registerGfx(targetRes, appResource, spec)
    local ok, added, err = pcall(function()
        return exports[targetRes]:AddCustomApp({
            id          = spec.id,
            label       = spec.name,
            description = spec.description or spec.name,
            developer   = spec.developer or "FrameZero Development",
            ui          = resolveNuiUrl(appResource, spec),
            icon        = resolveIconUrl(appResource, spec),
            defaultApp  = spec.defaultApp ~= false,
            category    = spec.game and "game" or "utility",
            onOpen      = spec.onOpen,
            onClose     = spec.onClose,
        })
    end)
    if ok and added ~= false then return true end
    return false, (ok and err or added)
end

local FZ_SMARTPHONE_RESERVED = {
    tappay = "fz_tappay",
}

local function fzSmartphoneAppId(appId)
    local key = tostring(appId or "")
    return FZ_SMARTPHONE_RESERVED[key] or key
end

local function registerFzSmartphone(targetRes, appResource, spec)
    local uiPath = trimLeadingSlash(spec.uiPath or spec.ui or "ui/index.html")
    local rawUi = (spec.nuiUrl and spec.nuiUrl ~= "") and spec.nuiUrl or ("%s/%s"):format(appResource, uiPath)
    local uiVal = appendHostQuery(rawUi, appResource, spec, targetRes)
    local resolvedId = fzSmartphoneAppId(spec.id)
    local background = spec.background or spec.colors or (type(spec.iconColors) == "table" and spec.iconColors.background) or nil
    local accent = spec.accent or (type(spec.iconColors) == "table" and spec.iconColors.accent) or nil
    local ok, added, err = pcall(function()
        return exports[targetRes]:AddCustomApp({
            identifier             = resolvedId,
            resource               = appResource,
            name                   = spec.name,
            subtitle               = spec.subtitle,
            description            = spec.description or spec.name,
            developer              = spec.developer or "FrameZero Development",
            category               = spec.category or (spec.game and "Games" or "Utilities"),
            version                = spec.version,
            whatsNew               = spec.whatsNew,
            age                    = spec.age or spec.ageRating,
            ageRating              = spec.ageRating or spec.age,
            rating                 = spec.rating,
            parentApp              = spec.parentApp or spec.parent,
            accent                 = accent,
            background             = background,
            colors                 = spec.colors or background,
            iconColors             = spec.iconColors or (background and { background = background, accent = accent } or nil),
            iconGlyph              = spec.iconGlyph or spec.glyph,
            notifications          = spec.notifications or spec.notificationCategories,
            notificationCategories = spec.notificationCategories or spec.notifications,
            ui                     = uiVal,
            icon                   = resolveIconUrl(appResource, spec),
            images                 = spec.images,
            size                   = spec.size or 4200,
            price                  = spec.price or 0,
            fixBlur                = spec.fixBlur ~= false,
            game                   = spec.game == true,
            landscape              = spec.landscape == true,
            keepOpen               = spec.keepOpen == true,
            devices                = spec.devices,
            wifi                   = spec.wifi,
            job                    = spec.job or spec.allowedJobs,
            requires               = spec.requires,
            defaultApp             = spec.defaultApp ~= false,
            preinstalled           = spec.defaultApp ~= false,
            onOpen                 = spec.onOpen,
            onClose                = spec.onClose,
            onUse                  = spec.onUse,
            onDelete               = spec.onDelete,
        })
    end)
    if ok and added ~= false then return true end
    return false, (ok and err or added)
end

local function unregisterFzSmartphone(targetRes, appId)
    pcall(function()
        exports[targetRes]:RemoveCustomApp(fzSmartphoneAppId(appId))
    end)
end

local function fzSmartphoneSendMessage(targetRes, appId, payload)
    exports[targetRes]:SendCustomAppMessage(fzSmartphoneAppId(appId), payload)
end

local function fzSmartphoneNotify(targetRes, appId, title, text)
    local resolvedId = fzSmartphoneAppId(appId)
    exports[targetRes]:SendCustomAppNotification(resolvedId, {
        app     = resolvedId,
        title   = title,
        content = text,
        body    = text,
    })
end

local function fzSmartphoneSetOpen(targetRes, open)
    if open and exports[targetRes].OpenPhone then
        exports[targetRes]:OpenPhone()
    elseif not open and exports[targetRes].ClosePhone then
        exports[targetRes]:ClosePhone()
    elseif exports[targetRes].ToggleOpen then
        exports[targetRes]:ToggleOpen(open)
    end
end

local function registerSuty(targetRes, appResource, spec)
    local uiPath = trimLeadingSlash(spec.uiPath or spec.ui or "ui/index.html")
    local ok, added, err = pcall(function()
        return exports[targetRes]:AddCustomApp({
            identifier  = spec.id,
            name        = spec.name,
            description = spec.description or spec.name,
            developer   = spec.developer or "FrameZero Development",
            ui          = ("%s/%s"):format(appResource, uiPath),
            icon        = resolveIconUrl(appResource, spec),
            size        = spec.size or 4200,
            preinstalled = spec.defaultApp ~= false,
            onOpen      = spec.onOpen,
            onClose     = spec.onClose,
        })
    end)
    if ok and added ~= false then return true end
    return false, (ok and err or added)
end

-- sky_phone: a doc diz que "ui"/"icon" locais (web/...) são do resource que chama; aqui vai a URL completa.
-- sky_phone: the docs say local "ui"/"icon" (web/...) belong to the calling resource; here the full URL is used.
local function registerSky(targetRes, appResource, spec)
    local ok, added, err = pcall(function()
        return exports[targetRes]:AddCustomApp({
            id               = tostring(spec.id):lower(),
            name             = spec.name,
            description      = spec.description or spec.name,
            developer        = spec.developer or "FrameZero Development",
            ui               = resolveNuiUrl(appResource, spec, "sky"),
            icon             = resolveIconUrl(appResource, spec),
            defaultInstalled = spec.defaultApp ~= false,
            category         = spec.game and "games" or "utilities",
            permissions      = { "notifications" },
            onOpen           = spec.onOpen,
            onClose          = spec.onClose,
        })
    end)
    if ok and added ~= false then return true end
    return false, (ok and err or added)
end

local function registerOph3z(targetRes, appResource, spec)
    local ok, res = pcall(function()
        return exports[targetRes]:RegisterApp({
            id          = spec.id,
            label       = spec.name,
            developer   = spec.developer or "FrameZero Development",
            description = spec.description or spec.name,
            place       = "grid",
            share       = false,
            icon        = ("nui://%s/%s"):format(appResource, trimLeadingSlash(spec.iconPath or "ui/icon.svg")),
            ui          = ("nui://%s/%s"):format(appResource, trimLeadingSlash(spec.uiPath or spec.ui or "ui/index.html")),
        })
    end)
    if ok and res ~= false then return true end
    return false, res
end

local function registerApex(targetRes, appResource, spec)
    local ok, added = pcall(function()
        return exports[targetRes]:RegisterApp({
            id          = spec.id,
            name        = spec.name,
            description = spec.description or spec.name,
            icon        = resolveIconUrl(appResource, spec),
            url         = resolveNuiUrl(appResource, spec, "apex"),
            defaultApp  = spec.defaultApp ~= false,
        })
    end)
    if ok and added ~= false then return true end
    return false, added
end

local function yseriesSendMessage(targetRes, appId, payload)
    exports[targetRes]:SendAppMessage(appId, payload)
end

local function yseriesNotify(targetRes, appId, title, text)
    if exports[targetRes].SendNotification then
        exports[targetRes]:SendNotification({ app = appId, title = title, text = text })
    end
end

local function buildCodemRedirectHtml(url)
    return ('<!DOCTYPE html><html><head><meta charset="utf-8"><style>html,body{width:100%%;height:100%%;margin:0;background:#000}</style></head><body><script>location.replace(%q);</script></body></html>'):format(url)
end

local function registerTgiann(targetRes, appResource, spec)
    local background = spec.background or spec.colors or (type(spec.iconColors) == "table" and spec.iconColors.background) or nil
    local accent = spec.accent or (type(spec.iconColors) == "table" and spec.iconColors.accent) or nil
    local iconColors = spec.iconColors
    if not iconColors and (background or accent) then
        iconColors = { background = background, accent = accent }
    end
    local ok, added, reason = pcall(function()
        return exports[targetRes]:AddPhoneApp({
            identifier             = spec.id,
            name                   = spec.name,
            description            = spec.description or spec.name,
            developer              = spec.developer or "FrameZero Development",
            defaultApp             = spec.defaultApp ~= false,
            size                   = spec.size or 4200,
            ui                     = resolveNuiUrl(appResource, spec, "tgiann"),
            icon                   = resolveIconUrl(appResource, spec),
            iconGlyph              = spec.iconGlyph or spec.glyph,
            iconColors             = iconColors,
            price                  = spec.price or 0,
            fixBlur                = spec.fixBlur ~= false,
            game                   = spec.game == true,
            parentApp              = spec.parentApp or spec.parent,
            category               = spec.category,
            ageRating              = spec.ageRating or spec.age,
            notificationCategories = spec.notificationCategories or spec.notifications,
            onOpen                 = spec.onOpen,
            onClose                = spec.onClose,
        })
    end)
    if ok and added ~= false then return true end
    return false, (ok and reason or added)
end

local function registerCodem(targetRes, appResource, spec)
    local uiUrl = resolveNuiUrl(appResource, spec, "codem")
    local ok, added, reason = pcall(function()
        return exports[targetRes]:AddCustomApp({
            identifier   = spec.id,
            name         = spec.name,
            icon         = resolveIconUrl(appResource, spec),
            ui           = buildCodemRedirectHtml(uiUrl),
            description  = spec.description or spec.name,
            defaultApp   = spec.defaultApp ~= false,
            notification = true,
            job          = spec.job or spec.allowedJobs,
        })
    end)
    if ok and added ~= false then return true end
    return false, (ok and reason or added)
end

local function registerHighPhone(targetRes, appResource, spec)
    local labelEntry = {
        label       = spec.name,
        description = spec.description or spec.name,
    }
    local lang = (Config and Config.Locale) or "en"
    local bg = (type(spec.colors) == "table" and spec.colors[1])
        or (type(spec.background) == "table" and spec.background[1])
        or spec.accent
        or "#1c1c1e"
    local ok, added = pcall(function()
        return exports[targetRes]:addApplication(spec.id, {
            developer   = spec.developer or "FrameZero Development",
            preAdded    = spec.defaultApp ~= false,
            removable   = true,
            inAppStore  = true,
            size        = (tonumber(spec.size) or 4200) / 1000,
            icon        = {
                imageUrl   = resolveIconUrl(appResource, spec),
                background = bg,
            },
            externalUrl = resolveNuiUrl(appResource, spec, "high"),
        }, {
            en     = labelEntry,
            [lang] = labelEntry,
        })
    end)
    if ok and added ~= false then return true end
    return false, added
end

local function registerCylex(targetRes, appResource, spec)
    local ok, added, reason = pcall(function()
        return exports[targetRes]:AddCustomApp({
            appId            = spec.id,
            label            = spec.name,
            icon             = resolveIconUrl(appResource, spec),
            ui               = resolveNuiUrl(appResource, spec, "cylex"),
            defaultInstalled = spec.defaultApp ~= false,
        })
    end)
    if ok and added ~= false then return true end
    return false, (ok and reason or added)
end

local function register17Mov(targetRes, appResource, spec)
    local ok, added = pcall(function()
        local e = exports[targetRes]
        local uiUrl = resolveNuiUrl(appResource, spec, "17mov")
        local iconUrl = resolveIconUrl(appResource, spec)
        if e.AddApplication then
            e:AddApplication({
                name           = spec.id,
                label          = spec.name,
                ui             = uiUrl,
                icon           = iconUrl,
                iconBackground = {
                    angle  = 135,
                    colors = spec.colors or spec.background or { "#2c2c2e", "#1c1c1e" },
                },
                default      = false,
                preInstalled = spec.defaultApp ~= false,
                resourceName = appResource,
                rating       = tonumber(spec.rating) or 4.8,
            })
            return true
        end
        if e.AddCustomApp then
            return e:AddCustomApp({
                id          = spec.id,
                name        = spec.name,
                description = spec.description or spec.name,
                icon        = iconUrl,
                ui          = uiUrl,
                defaultApp  = spec.defaultApp ~= false,
            })
        end
        return false
    end)
    if ok and added ~= false then return true end
    return false, added
end

local function unregister17Mov(targetRes, appId)
    pcall(function()
        local e = exports[targetRes]
        if e.RemoveApplication then
            e:RemoveApplication({ name = appId })
        elseif e.RemoveCustomApp then
            e:RemoveCustomApp(appId)
        end
    end)
end

local function mov17SendMessage(targetRes, appId, payload)
    local e = exports[targetRes]
    if e.SendAppMessage then
        e:SendAppMessage(appId, payload)
    elseif e.SendCustomAppMessage then
        e:SendCustomAppMessage(appId, payload)
    end
end

local function removeById(fnName)
    return function(targetRes, appId)
        pcall(function() exports[targetRes][fnName](exports[targetRes], appId) end)
    end
end

-- payload { action = "x", data = ... } vira (action, data); qualquer outro vira ("message", payload)
-- payload { action = "x", data = ... } becomes (action, data); anything else becomes ("message", payload)
local function gfxSendMessage(targetRes, appId, payload)
    local action, data = "message", payload
    if type(payload) == "table" and payload.action then action, data = payload.action, payload.data end
    exports[targetRes]:SendCustomAppMessage(appId, action, data)
end

-- Adaptadores
-- Definição de um celular (usada pelos já configurados abaixo e por RegisterPhoneAdapter):
--   resources   = { "resource1", "resource2" }   nomes possíveis do celular (padrão: o próprio nome)
--   register    = function(targetRes, appResource, spec) return true | false, erro end
--   unregister  = function(targetRes, appId) end
--   sendMessage = function(targetRes, appId, payload) end   (opcional) mensagem do app para a NUI
--   notify      = function(targetRes, appId, title, text) end (opcional) banner de notificação do app
--   keepAlive   = 120000                                    (opcional) reenvia o registro a cada X ms,
--                                                           para celulares que perdem apps custom

local function lbSendMessage(targetRes, appId, payload)
    exports[targetRes]:SendCustomAppMessage(appId, payload)
end

local function fzSendMessage(targetRes, appId, payload)
    exports[targetRes]:sendCustomAppMessage(appId, payload)
end

local function fzPhoneNotify(targetRes, appId, title, text)
    exports[targetRes]:showNotification({ title = title, body = text, appId = appId })
end

-- Banner de notificação do app no celular (opcional por celular).
-- App notification banner on the phone (optional per phone).
local function lbNotify(targetRes, appId, title, text)
    exports[targetRes]:SendNotification({ app = appId, title = title, content = text })
end

local function withTabletDevices(spec)
    if type(spec.devices) == "table" and #spec.devices > 0 then return spec end
    local copy = {}
    for k, v in pairs(spec) do copy[k] = v end
    copy.devices = { "tablet" }
    return copy
end

local function registerFzTablet(targetRes, appResource, spec)
    if exports[targetRes].addCustomApp then
        return registerFzPhone(targetRes, appResource, spec)
    end
    return false, "framezero_tablet does not expose addCustomApp"
end

local function unregisterFzTablet(targetRes, appId)
    if exports[targetRes].removeCustomApp then
        unregisterFzPhone(targetRes, appId)
    end
end

local function fzTabletSendMessage(targetRes, appId, payload)
    if exports[targetRes].sendCustomAppMessage then
        exports[targetRes]:sendCustomAppMessage(appId, payload)
    end
end

local function fzTabletNotify(targetRes, appId, title, text)
    if exports[targetRes].showNotification then
        exports[targetRes]:showNotification({ title = title, body = text, appId = appId })
    end
end

local BUILTIN_ADAPTERS = {
    { name = "framezero_smartphone", resources = { "framezero_smartphone" }, register = registerFzSmartphone, unregister = unregisterFzSmartphone, sendMessage = fzSmartphoneSendMessage, notify = fzSmartphoneNotify, setOpen = fzSmartphoneSetOpen },
    { name = "lb-phone",  resources = { "lb-phone" },  shadowProviders = { "framezero_smartphone" }, register = registerLbFamily, unregister = unregisterLbFamily, sendMessage = lbSendMessage, notify = lbNotify },
    { name = "lb-tablet", resources = { "lb-tablet" }, isTablet = true, shadowProviders = { "framezero_tablet", "framezero_smartphone" }, register = registerLbFamily, unregister = unregisterLbFamily, sendMessage = lbSendMessage, notify = lbNotify },
    { name = "framezero_tablet", resources = { "framezero_tablet" }, isTablet = true, register = registerFzTablet, unregister = unregisterFzTablet, sendMessage = fzTabletSendMessage, notify = fzTabletNotify },
    {
        name       = "smartphone", -- Jester
        resources  = { "smartphone" },
        shadowProviders = { "framezero_smartphone" },
        register   = function(_, appResource, spec) return registerSmartphone(appResource, spec) end,
        unregister = function(_, appId) return unregisterSmartphone(appId) end,
        notify     = function(_, appId, title, text)
            TriggerEvent("smartphone:pusher", "CUSTOM_NOTIFY", { app = appId, title = title, subtitle = text })
        end,
        keepAlive  = 120000, -- a home do Jester perde os apps custom quando a NUI reinicia / the Jester home loses the custom apps when the NUI restarts
    },
    { name = "yseries",       resources = { "yseries", "yphone", "yflip-phone" }, shadowProviders = { "framezero_smartphone" }, register = registerYSeries,   unregister = unregisterYSeries, sendMessage = yseriesSendMessage, notify = yseriesNotify },
    { name = "tgiann-phone",  resources = { "tgiann-phone" },                       shadowProviders = { "framezero_smartphone" }, register = registerTgiann,    unregister = removeById("RemovePhoneApp"), sendMessage = function(t, id, p) exports[t]:SendPhoneAppMessage(id, p) end },
    { name = "codem-phone",   resources = { "codem-phone" },                        shadowProviders = { "framezero_smartphone" }, register = registerCodem,     unregister = removeById("RemoveCustomApp"), sendMessage = function(t, id, p) exports[t]:SendCustomAppMessage(id, p) end },
    { name = "high-phone",    resources = { "high-phone" },                         shadowProviders = { "framezero_smartphone" }, register = registerHighPhone, unregister = function() end, sendMessage = function(t, id, p) exports[t]:sendAppNui(id, p) end },
    { name = "cylex_phone",   resources = { "cylex_phone" },                        shadowProviders = { "framezero_smartphone" }, register = registerCylex,     unregister = removeById("RemoveCustomApp"), sendMessage = function(t, id, p) exports[t]:SendCustomNUIMessage(id, p) end },
    { name = "gksphone",      resources = { "gksphone" },                         shadowProviders = { "framezero_smartphone" }, register = registerGksPhone,  unregister = unregisterGksPhone },
    { name = "qs-smartphone", resources = { "qs-smartphone-pro", "qs-smartphone" }, shadowProviders = { "framezero_smartphone" }, register = registerQuasar, unregister = unregisterQuasar },
    {
        name = "gfx-phone", resources = { "gfx-phone" }, register = registerGfx, unregister = removeById("RemoveCustomApp"),
        sendMessage = gfxSendMessage,
        notify = function(targetRes, appId, title, text)
            exports[targetRes]:SendCustomAppNotification(appId, { title = title, body = text })
        end,
    },
    {
        name = "suty-phone", resources = { "suty-phone" }, shadowProviders = { "framezero_smartphone" }, register = registerSuty, unregister = removeById("RemoveCustomApp"),
        sendMessage = function(targetRes, appId, payload) exports[targetRes]:SendCustomAppMessage(appId, payload) end,
        notify = function(targetRes, appId, title, text)
            exports[targetRes]:SendCustomAppNotification(appId, { title = title, content = text })
        end,
    },
    {
        name = "sky-phone", resources = { "sky_phone", "af_phone" }, shadowProviders = { "framezero_smartphone" }, register = registerSky, unregister = removeById("RemoveCustomApp"),
        sendMessage = function(targetRes, appId, payload) exports[targetRes]:SendCustomAppMessage(tostring(appId):lower(), payload) end,
        notify = function(targetRes, appId, title, text)
            exports[targetRes]:SendCustomAppNotification(tostring(appId):lower(), { title = title, text = text })
        end,
    },
    {
        name = "af_phone", resources = { "af_phone" }, shadowProviders = { "framezero_smartphone" }, register = registerSky, unregister = removeById("RemoveCustomApp"),
        sendMessage = function(targetRes, appId, payload) exports[targetRes]:SendCustomAppMessage(tostring(appId):lower(), payload) end,
        notify = function(targetRes, appId, title, text)
            exports[targetRes]:SendCustomAppNotification(tostring(appId):lower(), { title = title, text = text })
        end,
    },
    {
        name = "ak47_phone", resources = { "ak47_phone" },
        register = function() return false, "ak47_phone requires built-in apps" end,
        unregister = function() end,
        notify = function(_, appId, title, text)
            TriggerEvent("ak47_phone:client:notification", { app_id = appId or "settings", title = title, body = text })
        end,
    },
    { name = "oph3z-phone", resources = { "oph3z-phone" }, register = registerOph3z, unregister = function() end },
    {
        name = "apex_phone", resources = { "apex_phone" }, register = registerApex, unregister = removeById("UnregisterApp"),
        notify = function(targetRes, appId, title, text)
            exports[targetRes]:SendNotification(appId, title, text)
        end,
    },
    { name = "17mov_Phone", resources = { "17mov_Phone" }, shadowProviders = { "framezero_smartphone" }, register = register17Mov, unregister = unregister17Mov, sendMessage = mov17SendMessage },
}

-- Spec do app + ajustes específicos de um celular (spec.overrides["lb-phone"] = { size = 6000 }).
-- App spec + phone-specific tweaks (spec.overrides["lb-phone"] = { size = 6000 }).
local function specFor(adapterName, spec)
    local override = spec.overrides and spec.overrides[adapterName]
    local merged = {}
    for k, v in pairs(spec) do merged[k] = v end
    if override then
        for k, v in pairs(override) do merged[k] = v end
    end
    return merged
end

local activeAppsByAdapter = {}

local function sendLifecycleToAdapter(adapterName, appId, action)
    local def = ADAPTERS[adapterName]
    local targetRes = def and def.sendMessage and resolveStartedResource(adapterName)
    if targetRes and appId then
        pcall(def.sendMessage, targetRes, appId, {
            __framezeroLifecycle = true,
            action = action,
        })
    end
end

local function attachLifecycleHooks(adapterName, spec)
    local appId = spec.id
    local origOpen = spec.onOpen
    local origClose = spec.onClose

    spec.onOpen = function(...)
        activeAppsByAdapter[adapterName] = appId
        sendLifecycleToAdapter(adapterName, appId, "open")
        if origOpen then
            return origOpen(...)
        end
    end

    spec.onClose = function(...)
        if activeAppsByAdapter[adapterName] == appId then
            activeAppsByAdapter[adapterName] = nil
        end
        sendLifecycleToAdapter(adapterName, appId, "close")
        if origClose then
            return origClose(...)
        end
    end
    return spec
end

local registerOn

-- Reenvia os registros de um celular: apps registrados só nele e apps registrados com "auto".
-- Resends a phone's registrations: apps registered only on it and apps registered with "auto".
local function refreshAdapter(adapterName)
    for appResource, adapters in pairs(registeredByResource) do
        local byId = adapters[adapterName]
        local autoMap = autoApps[appResource]
        if byId and GetResourceState(appResource) == "started" then
            for appId, entry in pairs(byId) do
                if not (autoMap and autoMap[appId]) then
                    registerOn(adapterName, appResource, entry.spec)
                end
            end
        end
    end
    for appResource, specMap in pairs(autoApps) do
        if GetResourceState(appResource) == "started" then
            local def = ADAPTERS[adapterName]
            local shadowed = def and def.shadowWhenAuto and resolveStartedResource(def.shadowWhenAuto, true) and not (exports[adapterName] and exports[adapterName].addCustomApp)
            if not shadowed and resolveStartedResource(adapterName, true) then
                for _, spec in pairs(specMap) do
                    registerOn(adapterName, appResource, spec)
                end
            end
        end
    end
end

local function ensureKeepAlive(adapterName)
    if keepAliveStarted[adapterName] then return end
    keepAliveStarted[adapterName] = true
    CreateThread(function()
        while true do
            local def = ADAPTERS[adapterName]
            Wait((def and def.keepAlive) or 120000)
            if resolveStartedResource(adapterName) then
                refreshAdapter(adapterName)
            end
        end
    end)
end

registerOn = function(adapterName, appResource, spec)
    local def = ADAPTERS[adapterName]
    if not def then
        return false, "unknown adapter: " .. tostring(adapterName)
    end

    local finalSpec = attachLifecycleHooks(adapterName, specFor(adapterName, spec))
    local targetRes = resolveStartedResource(adapterName)

    -- Fica guardado mesmo com o celular parado: quando ele iniciar, o registro é refeito.
    -- Kept even while the phone is stopped: when it starts, the registration is redone.
    registeredByResource[appResource] = registeredByResource[appResource] or {}
    registeredByResource[appResource][adapterName] = registeredByResource[appResource][adapterName] or {}
    registeredByResource[appResource][adapterName][finalSpec.id] = {
        id        = finalSpec.id,
        spec      = finalSpec,
        targetRes = targetRes,
    }

    if not targetRes then
        return false, adapterName .. " not started"
    end

    if def.keepAlive then
        ensureKeepAlive(adapterName)
    end

    local ok, registered, err = pcall(def.register, targetRes, appResource, finalSpec)
    if not ok then
        return false, registered
    end

    -- Aviso opcional ao app: roda a cada registro bem-sucedido (inclusive quando o celular reinicia).
    -- Optional notice to the app: runs on every successful registration (including when the phone restarts).
    if registered and type(finalSpec.onRegistered) == "function" then
        pcall(finalSpec.onRegistered, adapterName, targetRes)
    end
    return registered, err
end

-- Alguns celulares só aceitam apps alguns instantes depois de iniciar. Se recusar de primeira,
-- tenta de novo algumas vezes (1.5s, 3.5s, 6s) antes de avisar no console.
-- Some phones only accept apps a few moments after starting. If it refuses at first,
-- it retries a few times (1.5s, 3.5s, 6s) before warning in the console.
local RETRY_DELAYS = { 1500, 3500, 6000 }

local function stillWanted(appResource, adapterName, spec)
    local autoMap = autoApps[appResource]
    if autoMap and autoMap[spec.id] == spec then return true end
    local byId = registeredByResource[appResource] and registeredByResource[appResource][adapterName]
    return byId ~= nil and byId[spec.id] ~= nil
end

local function registerWithRetry(adapterName, appResource, spec, attempt)
    attempt = attempt or 1
    local ok, err = registerOn(adapterName, appResource, spec)
    if ok or not resolveStartedResource(adapterName) then
        return ok, err
    end

    local delay = RETRY_DELAYS[attempt]
    if not delay then
        print(("^1[framezero_bridge] %s recusou o app %s: %s^0"):format(adapterName, tostring(spec.id), tostring(err)))
        return false, err
    end

    SetTimeout(delay, function()
        if GetResourceState(appResource) ~= "started" or not stillWanted(appResource, adapterName, spec) then
            return
        end
        registerWithRetry(adapterName, appResource, spec, attempt + 1)
    end)
    return ok, err
end

local registeredToggleEvents = {}

function PhoneApps.RegisterAdapter(name, def)
    if type(name) ~= "string" or name == "" or name == "auto" then
        return false, "invalid adapter name"
    end
    if type(def) ~= "table" or type(def.register) ~= "function" then
        return false, "adapter needs a register function"
    end

    local copy = {}
    for k, v in pairs(def) do copy[k] = v end
    copy.resources = (type(def.resources) == "table" and #def.resources > 0) and def.resources or { name }

    if not ADAPTERS[name] then
        ADAPTER_ORDER[#ADAPTER_ORDER + 1] = name
    end
    ADAPTERS[name] = copy

    if type(copy.toggleEvent) == "string" and copy.toggleEvent ~= "" then
        local evKey = copy.toggleEvent .. "::" .. name
        if not registeredToggleEvents[evKey] then
            registeredToggleEvents[evKey] = true
            AddEventHandler(copy.toggleEvent, function(isOpen)
                local appId = activeAppsByAdapter[name]
                if appId then
                    sendLifecycleToAdapter(name, appId, isOpen and "open" or "close")
                end
            end)
        end
    end

    -- Apps registrados com "auto" antes do celular ser cadastrado entram agora.
    -- Apps registered with "auto" before the phone was registered are added now.
    if resolveStartedResource(name) then
        refreshAdapter(name)
    end
    return true
end

for _, def in ipairs(BUILTIN_ADAPTERS) do
    PhoneApps.RegisterAdapter(def.name, def)
end

function PhoneApps.IsStarted(adapterName)
    if adapterName == nil or adapterName == "auto" then
        return #PhoneApps.GetStarted() > 0
    end
    return resolveStartedResource(adapterName) ~= nil
end

function PhoneApps.GetStarted()
    local list = {}
    for _, name in ipairs(ADAPTER_ORDER) do
        if resolveStartedResource(name, true) then
            list[#list + 1] = name
        end
    end
    return list
end

function PhoneApps.DebugDump()
    local autoList = {}
    for appRes, specMap in pairs(autoApps) do
        local ids = {}
        for id in pairs(specMap) do
            ids[#ids + 1] = tostring(id)
        end
        table.sort(ids)
        autoList[#autoList + 1] = ("%s:[%s]"):format(tostring(appRes), table.concat(ids, ","))
    end
    table.sort(autoList)
    return {
        startedPhones = PhoneApps.GetStarted(),
        autoApps = autoList,
    }
end

function PhoneApps.Register(adapterName, spec)
    if type(spec) ~= "table" or not spec.id or not spec.name then
        return false, "invalid spec"
    end

    local appResource = spec.resource or GetInvokingResource() or GetCurrentResourceName()

    if adapterName == nil or adapterName == "auto" then
        autoApps[appResource] = autoApps[appResource] or {}
        autoApps[appResource][spec.id] = spec

        local registered = {}
        for _, name in ipairs(ADAPTER_ORDER) do
            local def = ADAPTERS[name]
            local targetRes = resolveStartedResource(name, true)
            local shadowed = def and def.shadowWhenAuto and resolveStartedResource(def.shadowWhenAuto, true) and not (targetRes and exports[targetRes].addCustomApp)
            if targetRes and not shadowed then
                local ok = registerWithRetry(name, appResource, spec)
                if ok then
                    registered[#registered + 1] = name
                end
            end
        end
        -- Sem celular iniciado ainda não é erro: o app entra quando o celular iniciar.
        -- No started phone yet is not an error: the app is added when the phone starts.
        return true, registered
    end

    return registerWithRetry(adapterName, appResource, spec)
end

function PhoneApps.Unregister(adapterName, appId, appResource)
    appResource = appResource or GetInvokingResource() or GetCurrentResourceName()
    local entries = registeredByResource[appResource]

    if adapterName == "all" or adapterName == "auto" or not adapterName then
        if appId then
            if autoApps[appResource] then
                autoApps[appResource][appId] = nil
                if not next(autoApps[appResource]) then
                    autoApps[appResource] = nil
                end
            end
            if entries then
                for name, byId in pairs(entries) do
                    local entry = byId[appId]
                    local targetRes = resolveStartedResource(name) or (entry and entry.targetRes)
                    local def = ADAPTERS[name]
                    if targetRes and def and def.unregister then
                        pcall(def.unregister, targetRes, appId)
                    end
                    byId[appId] = nil
                end
            end
        else
            autoApps[appResource] = nil
            if entries then
                for name, byId in pairs(entries) do
                    local targetRes = resolveStartedResource(name)
                    local def = ADAPTERS[name]
                    if def and def.unregister then
                        for id, entry in pairs(byId) do
                            local res = targetRes or entry.targetRes
                            if res then
                                pcall(def.unregister, res, id)
                            end
                        end
                    end
                end
                registeredByResource[appResource] = nil
            end
        end
        return true
    end

    local byId = entries and entries[adapterName]
    local targetRes = resolveStartedResource(adapterName)
    local def = ADAPTERS[adapterName]
    if byId then
        if appId then
            local entry = byId[appId]
            local res = targetRes or (entry and entry.targetRes)
            if res and def and def.unregister then
                pcall(def.unregister, res, appId)
            end
            byId[appId] = nil
        else
            for id, entry in pairs(byId) do
                local res = targetRes or entry.targetRes
                if res and def and def.unregister then
                    pcall(def.unregister, res, id)
                end
            end
            entries[adapterName] = nil
        end
    elseif targetRes and appId and def and def.unregister then
        pcall(def.unregister, targetRes, appId)
    end
    return true
end

function PhoneApps.SendMessage(appId, payload)
    if not appId then return false end
    local sent = false
    for _, name in ipairs(ADAPTER_ORDER) do
        local def = ADAPTERS[name]
        local targetRes = def and def.sendMessage and resolveStartedResource(name, true)
        if targetRes and pcall(def.sendMessage, targetRes, appId, payload) then
            sent = true
        end
    end
    return sent
end

-- Notificação do app pelo próprio celular. Retorna true se algum celular mostrou o banner.
-- App notification through the phone itself. Returns true if any phone showed the banner.
function PhoneApps.Notify(appId, title, text)
    if not appId then return false end
    local shown = false
    for _, name in ipairs(ADAPTER_ORDER) do
        local def = ADAPTERS[name]
        local targetRes = def and def.notify and resolveStartedResource(name, true)
        if targetRes and pcall(def.notify, targetRes, appId, title, text) then
            shown = true
        end
    end
    return shown
end

local function applyDeviceOpen(name, targetRes, open)
    local def = ADAPTERS[name]
    if def and type(def.setOpen) == "function" then
        return pcall(def.setOpen, targetRes, open)
    elseif name == "lb-phone" or name == "lb-tablet" or name == "yseries" then
        return pcall(function() exports[targetRes]:ToggleOpen(open, false) end)
    elseif name == "framezero_tablet" then
        return pcall(function()
            if exports[targetRes].ToggleOpen then
                exports[targetRes]:ToggleOpen(open)
            elseif open and exports[targetRes].open then
                exports[targetRes]:open()
            elseif not open and exports[targetRes].close then
                exports[targetRes]:close()
            end
        end)
    end
    return false
end

function PhoneApps.SetOpen(isOpen)
    local open = isOpen == true
    local handled = false
    -- Abre/fecha apenas celulares primeiro para não fechar o celular abrindo o tablet em seguida
    -- Opens/closes phones only first, so the phone is not closed by opening the tablet right after
    for _, name in ipairs(ADAPTER_ORDER) do
        local def = ADAPTERS[name]
        if def and not def.isTablet then
            local targetRes = resolveStartedResource(name, true)
            if targetRes and applyDeviceOpen(name, targetRes, open) then
                handled = true
            end
        end
    end
    if not handled then
        for _, name in ipairs(ADAPTER_ORDER) do
            local def = ADAPTERS[name]
            if def and def.isTablet then
                local targetRes = resolveStartedResource(name, true)
                if targetRes and applyDeviceOpen(name, targetRes, open) then
                    handled = true
                end
            end
        end
    end
    return handled
end

-- Celular iniciado (ou reiniciado) depois do app: registra de novo (em 300ms e 2500ms para cobrir ordem de start).
-- Phone started (or restarted) after the app: registers again (at 300ms and 2500ms to cover the start order).
AddEventHandler("onClientResourceStart", function(startedRes)
    for _, adapterName in ipairs(ADAPTER_ORDER) do
        for _, candidate in ipairs(ADAPTERS[adapterName].resources) do
            if startedRes == candidate then
                for _, delay in ipairs({ 300, 2500 }) do
                    SetTimeout(delay, function()
                        if GetResourceState(startedRes) == "started" then
                            refreshAdapter(adapterName)
                        end
                    end)
                end
                break
            end
        end
    end
end)

-- Permite que um celular solicite reenvio imediato de todos os apps registrados (ex.: ao terminar login ou carregar NUI).
-- Lets a phone request an immediate resend of all registered apps (e.g. after login or NUI load).
AddEventHandler("framezero_bridge:phoneApps:refresh", function(adapterName)
    if type(adapterName) == "string" and ADAPTERS[adapterName] then
        if resolveStartedResource(adapterName) then
            refreshAdapter(adapterName)
        end
        return
    end
    for _, name in ipairs(ADAPTER_ORDER) do
        if resolveStartedResource(name) then
            refreshAdapter(name)
        end
    end
end)

AddEventHandler("onClientResourceStop", function(stoppedRes)
    if registeredByResource[stoppedRes] or autoApps[stoppedRes] then
        PhoneApps.Unregister("all", nil, stoppedRes)
    end
end)

-- Quando o celular/tablet fecha ou reabre com um app aberto na tela, pausa/retoma o app (ex.: áudio em segundo plano).
-- When the phone/tablet closes or reopens with an app open on screen, pauses/resumes the app (e.g. background audio).
for _, entry in ipairs({
    { event = "lb-phone:phoneToggled",   adapter = "lb-phone" },
    { event = "lb-tablet:tabletToggled", adapter = "lb-tablet" },
    { event = "framezero_tablet:tabletToggled", adapter = "framezero_tablet" },
}) do
    AddEventHandler(entry.event, function(isOpen)
        local appId = activeAppsByAdapter[entry.adapter]
        if appId then
            sendLifecycleToAdapter(entry.adapter, appId, isOpen and "open" or "close")
        end
    end)
end

-- Eventos oficiais de estado aberto/fechado do framezero_smartphone
-- Official open/closed state events of framezero_smartphone
AddEventHandler("framezero_smartphone:opened", function()
    local appId = activeAppsByAdapter["framezero_smartphone"]
    if appId then
        sendLifecycleToAdapter("framezero_smartphone", appId, "open")
    end
end)

AddEventHandler("framezero_smartphone:closed", function()
    local appId = activeAppsByAdapter["framezero_smartphone"]
    if appId then
        sendLifecycleToAdapter("framezero_smartphone", appId, "close")
    end
end)
