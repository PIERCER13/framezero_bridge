-- Suporte a sd-computers (Samuels Development) via ComputerApps backend registry.
-- Documentação mantida para servidores que utilizam sd-computers (API server-side: AddCustomApp, RemoveCustomApp, SendAppMessage).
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
