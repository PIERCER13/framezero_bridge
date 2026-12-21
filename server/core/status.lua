--[[
    FRAMEZERO BRIDGE - DIAGNÓSTICO / DIAGNOSTICS

    [PT] Comando fzstatus, pelo console do servidor ou por admin in-game com ACE command.fzstatus.
    [EN] The fzstatus command, from the server console or in-game admin with ACE command.fzstatus.
]]

RegisterCommand("fzstatus", function(src)
    local isConsole = src == 0
    if not isConsole and not IsPlayerAceAllowed(src, "command.fzstatus") then
        return
    end

    local info = framezero.API and framezero.API.Info and framezero.API.Info() or {}
    local lines = {
        "========== FRAMEZERO BRIDGE STATUS ==========",
        ("Versão:       %s"):format(tostring(info.version or framezero.Version)),
        ("Ready:        %s"):format(tostring(framezero.Ready)),
        ("Framework:    %s%s"):format(tostring(info.framework or "?"), info.vrpFlavor and (" (" .. info.vrpFlavor .. ")") or ""),
        ("Inventory:    %s"):format(tostring(info.inventory or "?")),
        ("Vehicles:     %s"):format(tostring(info.vehicles or "?")),
        ("Notify:       %s"):format(tostring(info.notify or "?")),
        ("Phone:        %s"):format(tostring(info.phone or "nenhum")),
        ("Tablet:       %s"):format(tostring(info.tablet or "nenhum")),
        ("Computer:     %s"):format(tostring(info.computer or "nenhum")),
        ("Dispatch:     %s"):format(tostring(info.dispatch or "none")),
        ("Doorlock:     %s"):format(tostring(info.doorlock or "none")),
        ("Appearance:   %s"):format(tostring(info.appearance or "none")),
        ("Weather:      %s"):format(tostring(info.weather or "none")),
        ("Medical:      %s"):format(tostring(info.medical or "framework")),
        ("Locale:       %s"):format(tostring(Config.Locale or "pt-br")),
        ("Debug:        %s"):format(tostring(framezero.IsDebugEnabled())),
        "=============================================",
    }

    for _, line in ipairs(lines) do
        print("^3[framezero]^0 " .. line)
        if not isConsole then
            TriggerClientEvent("chat:addMessage", src, { args = { "[fzstatus]", line } })
        end
    end
end, true)
