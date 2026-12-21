--[[
    FRAMEZERO BRIDGE - SD-PHONE (CLIENTE) / SD-PHONE (CLIENT)

    [PT] Adaptadores client-side independentes para sd-phone e sd-tablet (Samuels Development).
    [EN] Standalone client-side adapters for sd-phone and sd-tablet (Samuels Development).
]]

local function cleanPath(path)
    return tostring(path or ""):gsub("^/+", "")
end

local function appUiUrl(appResource, spec)
    if spec.nuiUrl and spec.nuiUrl ~= "" then return spec.nuiUrl end
    return ("https://cfx-nui-%s/%s"):format(appResource, cleanPath(spec.uiPath or spec.ui or "ui/index.html"))
end

local function appIconUrl(appResource, spec)
    if spec.iconUrl and spec.iconUrl ~= "" then return spec.iconUrl end
    return ("https://cfx-nui-%s/%s"):format(appResource, cleanPath(spec.iconPath or "ui/icon.svg"))
end

local function sdAppRegister(targetRes, appResource, spec)
    local ok, added, err = pcall(function()
        return exports[targetRes]:addCustomApp({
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
            ui          = appUiUrl(appResource, spec),
            icon        = appIconUrl(appResource, spec),
            images      = spec.images,
            onOpen      = spec.onOpen,
            onClose     = spec.onClose,
        })
    end)

    if ok and added then return true end
    if ok and type(err) == "string" and err:find("already registered", 1, true) then
        return true
    end
    return false, (ok and err or added)
end

local function sdAppUnregister(targetRes, appId)
    pcall(function()
        exports[targetRes]:removeCustomApp(appId)
    end)
end

local function sdAppSendMessage(targetRes, appId, payload)
    exports[targetRes]:sendCustomAppMessage(appId, payload)
end

local function sdAppNotify(targetRes, appId, title, text)
    local e = exports[targetRes]
    if e and e.showNotification then
        e:showNotification({ title = title, body = text, appId = appId })
    elseif e and e.SendNotification then
        e:SendNotification({ app = appId, title = title, content = text })
    end
end

local function sdDeviceSetOpen(targetRes, open)
    local e = exports[targetRes]
    if e and e.toggleOpen then
        e:toggleOpen(open)
    elseif e and e.ToggleOpen then
        e:ToggleOpen(open)
    end
end

local function registerSdPhoneAdapters()
    if not (framezero.PhoneApps and framezero.PhoneApps.RegisterAdapter) then
        return false
    end

    framezero.PhoneApps.RegisterAdapter("sd-phone", {
        resources   = { "sd-phone" },
        register    = sdAppRegister,
        unregister  = sdAppUnregister,
        sendMessage = sdAppSendMessage,
        notify      = sdAppNotify,
        setOpen     = sdDeviceSetOpen,
        toggleEvent = "sd-phone:phoneToggled",
    })

    framezero.PhoneApps.RegisterAdapter("sd-tablet", {
        resources   = { "sd-tablet" },
        isTablet    = true,
        register    = sdAppRegister,
        unregister  = sdAppUnregister,
        sendMessage = sdAppSendMessage,
        notify      = sdAppNotify,
        setOpen     = sdDeviceSetOpen,
        toggleEvent = "sd-tablet:tabletToggled",
    })

    return true
end

if not registerSdPhoneAdapters() then
    CreateThread(function()
        while not registerSdPhoneAdapters() do Wait(0) end
    end)
end
