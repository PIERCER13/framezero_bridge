--[[
    FRAMEZERO BRIDGE - LICENÇAS / LICENSES

    [PT] Licenças unificadas. Suporta esx_license, QBCore/Qbox metadata.licences e vRP.
    [EN] Unified licenses. Supports esx_license, QBCore/Qbox metadata.licences and vRP.
]]

framezero = framezero or {}
framezero.License = framezero.License or {}

function framezero.License.Has(src, licenseType)
    src = tonumber(src)
    if not src or not GetPlayerName(src) or type(licenseType) ~= "string" then return false end
    local fw = framezero.Active.framework and framezero.Active.framework.name

    if fw == "esx" and framezero.IsStarted("esx_license") then
        local p = promise.new()
        TriggerEvent("esx_license:checkLicense", src, licenseType, function(has) p:resolve(has == true) end)
        return Citizen.Await(p) == true
    elseif fw == "qbcore" or fw == "qbox" then
        local ok, QB = pcall(function() return exports["qb-core"]:GetCoreObject() end)
        local pl = ok and QB and QB.Functions and QB.Functions.GetPlayer(src)
        local licences = pl and pl.PlayerData and pl.PlayerData.metadata and pl.PlayerData.metadata.licences
        return type(licences) == "table" and licences[licenseType] == true
    elseif fw == "vrp" then
        return framezero.API and framezero.API.HasPermission(src, licenseType) == true
    end
    return false
end

function framezero.License.Add(src, licenseType)
    src = tonumber(src)
    if not src or not GetPlayerName(src) or type(licenseType) ~= "string" then return false end
    local fw = framezero.Active.framework and framezero.Active.framework.name

    if fw == "esx" and framezero.IsStarted("esx_license") then
        TriggerEvent("esx_license:addLicense", src, licenseType)
        return true
    elseif fw == "qbcore" or fw == "qbox" then
        local ok, QB = pcall(function() return exports["qb-core"]:GetCoreObject() end)
        local pl = ok and QB and QB.Functions and QB.Functions.GetPlayer(src)
        if not pl then return false end
        local licences = pl.PlayerData.metadata.licences or {}
        licences[licenseType] = true
        pl.Functions.SetMetaData("licences", licences)
        return true
    elseif fw == "vrp" then
        local uid = tonumber(framezero.API and framezero.API.GetPlayerId(src))
        if uid and vRP and vRP.addUserGroup then
            vRP.addUserGroup(uid, licenseType)
            return true
        end
    end
    return false
end

function framezero.License.Remove(src, licenseType)
    src = tonumber(src)
    if not src or not GetPlayerName(src) or type(licenseType) ~= "string" then return false end
    local fw = framezero.Active.framework and framezero.Active.framework.name

    if fw == "esx" and framezero.IsStarted("esx_license") then
        TriggerEvent("esx_license:removeLicense", src, licenseType)
        return true
    elseif fw == "qbcore" or fw == "qbox" then
        local ok, QB = pcall(function() return exports["qb-core"]:GetCoreObject() end)
        local pl = ok and QB and QB.Functions and QB.Functions.GetPlayer(src)
        if not pl then return false end
        local licences = pl.PlayerData.metadata.licences or {}
        licences[licenseType] = false
        pl.Functions.SetMetaData("licences", licences)
        return true
    elseif fw == "vrp" then
        local uid = tonumber(framezero.API and framezero.API.GetPlayerId(src))
        if uid and vRP and vRP.removeUserGroup then
            vRP.removeUserGroup(uid, licenseType)
            return true
        end
    end
    return false
end
