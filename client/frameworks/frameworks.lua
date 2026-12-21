--[[
    FRAMEZERO BRIDGE - FRAMEWORKS (CLIENTE) / FRAMEWORKS (CLIENT)

    [PT] O servidor decide o framework (e a variante do vRP); o cliente pergunta uma vez pelo callback
         "info".
    [EN] The server decides the framework (and the vRP variant); the client asks once through the "info"
         callback.
]]

framezero.Client = { info = nil, loaded = {}, isLoaded = false }

function framezero.Client.Info()
    if not framezero.Client.info then
        framezero.Client.info = framezero.Callback.Await("info", 10000) or { framework = "standalone", notify = "framework" }
    end
    return framezero.Client.info
end

-- Notificação / Notification
local VRP_STYLES = {
    vrpex     = { success = "sucesso", error = "negado", warning = "aviso", info = "importante" },
    creative  = { success = "verde", error = "vermelho", warning = "amarelo", info = "azul" },
}

-- Notificações que só têm export de cliente (17mov_Hud e gs-notify, conforme as docs)
-- Notifications that only have a client export (17mov_Hud and gs-notify, as in the docs)
local function providerNotify(name, kind, message, duration)
    if name == "17mov_Hud" then
        exports["17mov_Hud"]:ShowNotification(message, kind)
        return true
    elseif name == "gs-notify" then
        exports["gs-notify"]:Notify(nil, { type = kind, message = message, duration = duration })
        return true
    elseif name == "core_notify" then
        local fn = kind == "success" and "ShowSuccess" or kind == "error" and "ShowError" or kind == "warning" and "ShowWarning" or "ShowInfo"
        exports["core_notify"][fn](exports["core_notify"], message, false, duration)
        return true
    elseif name == "RxNotify" then
        exports["RxNotify"]:Notify("", message, kind == "warning" and "warn" or kind, duration)
        return true
    elseif name == "JustNotify" then
        exports["JustNotify"]:Notify("", message, duration, kind)
        return true
    end
    return false
end

RegisterNetEvent("framezero_bridge:client:notifyProvider", function(name, kind, message, duration)
    if type(name) ~= "string" or type(message) ~= "string" then return end
    pcall(providerNotify, name, framezero.NotifyType(kind), message, tonumber(duration) or 5000)
end)

function framezero.Client.Notify(kind, message, duration)
    kind, duration = framezero.NotifyType(kind), tonumber(duration) or 5000
    local info = framezero.Client.Info()

    if info.notify == "ox_lib" then
        exports.ox_lib:notify({ description = message, type = kind == "info" and "inform" or kind, duration = duration })
    elseif (info.notify == "17mov_Hud" or info.notify == "gs-notify" or info.notify == "core_notify" or info.notify == "RxNotify" or info.notify == "JustNotify") and pcall(providerNotify, info.notify, kind, message, duration) then
        return
    elseif info.framework == "esx" then
        TriggerEvent("esx:showNotification", message, kind == "warning" and "info" or kind, duration)
    elseif info.framework == "qbcore" or info.framework == "qbox" or info.framework == "aicore" then
        TriggerEvent("QBCore:Notify", message, kind == "info" and "primary" or kind, duration)
    elseif info.notify == "okokNotify" then
        exports.okokNotify:Alert("", message, duration, kind)
    elseif info.notify == "mythic_notify" then
        exports.mythic_notify:DoHudText(kind == "warning" and "inform" or kind, message)
    elseif info.framework == "tnet" then
        TriggerEvent("Notify", kind, message, math.floor(duration / 1000))
    elseif info.framework == "vrp" then
        local style = Config.Vrp.NotifyStyle
        if style == "auto" then style = (info.vrpFlavor == "vrpex" or info.vrpFlavor == "nyo-vrpex") and "vrpex" or "creative" end
        if style == "enchanted" then
            TriggerEvent("Notify", "Notificação", message, VRP_STYLES.creative[kind], duration)
        else
            TriggerEvent("Notify", VRP_STYLES[style][kind], message, duration)
        end
    else
        framezero.UI.Notify(kind, message, duration)
    end
end

-- Jogador carregado / Player loaded
local function playerLoaded()
    if framezero.Client.isLoaded then return end
    framezero.Client.isLoaded = true
    for _, cb in ipairs(framezero.Client.loaded) do
        local ok, err = pcall(cb)
        if not ok then framezero.Log("error", "OnPlayerLoaded: %s", err) end
    end
end

AddEventHandler("esx:playerLoaded", playerLoaded)
AddEventHandler("QBCore:Client:OnPlayerLoaded", playerLoaded)
AddEventHandler("ox:playerLoaded", playerLoaded)
AddEventHandler("ND:characterLoaded", playerLoaded)
AddEventHandler("playerSpawned", playerLoaded)       -- vRP · Creative · standalone

RegisterNetEvent("framezero_bridge:client:notify", function(kind, message, duration)
    framezero.Client.Notify(kind, message, duration)
end)

-- Bridge reiniciada com o jogador já dentro do servidor
-- Bridge restarted with the player already inside the server
CreateThread(function()
    Wait(2000)
    if NetworkIsPlayerActive(PlayerId()) and DoesEntityExist(PlayerPedId()) then playerLoaded() end
end)
