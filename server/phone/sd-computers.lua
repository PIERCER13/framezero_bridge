--[[
    FRAMEZERO BRIDGE - SD-COMPUTERS / SD-COMPUTERS

    [PT] Suporte ao sd-computers (Samuels Development) pelo registro ComputerApps. API do servidor:
         AddCustomApp, RemoveCustomApp, SendAppMessage.
    [EN] Support for sd-computers (Samuels Development) through the ComputerApps registry. Server API:
         AddCustomApp, RemoveCustomApp, SendAppMessage.
]]
local function registerSdComputers()
    if not (framezero.ComputerApps and framezero.ComputerApps.RegisterBackend) then return false end
    framezero.ComputerApps.RegisterBackend("sd-computers")
    return true
end

if not registerSdComputers() then
    CreateThread(function()
        while not registerSdComputers() do Wait(0) end
    end)
end
