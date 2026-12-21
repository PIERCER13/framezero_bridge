--[[
    FRAMEZERO BRIDGE - MENU DE CHEFIA (CLIENTE) / BOSS MENU (CLIENT)

    [PT] Menu de chefia unificado. Suporta esx_society, qb-management, qbx_management, okokBossMenu,
         codem-bossmenu e vms_bossmenu.
    [EN] Unified boss menu. Supports esx_society, qb-management, qbx_management, okokBossMenu,
         codem-bossmenu and vms_bossmenu.
]]

framezero = framezero or {}
framezero.BossMenu = framezero.BossMenu or {}

function framezero.BossMenu.Open(jobName)
    if not jobName or jobName == "" then
        local job = framezero.API and framezero.API.GetJob and framezero.API.GetJob()
        jobName = job and job.name
    end
    if not jobName or jobName == "" then return false end

    if framezero.IsStarted("qbx_management") then
        return pcall(function() exports.qbx_management:OpenBossMenu("job") end)
    elseif framezero.IsStarted("qb-management") then
        TriggerEvent("qb-bossmenu:client:OpenMenu")
        return true
    elseif framezero.IsStarted("okokBossMenu") then
        TriggerEvent("okokBossMenu:openMenu")
        return true
    elseif framezero.IsStarted("codem-bossmenu") then
        TriggerEvent("codem-bossmenu:OpenMenu")
        return true
    elseif framezero.IsStarted("vms_bossmenu") then
        return pcall(function() exports.vms_bossmenu:openBossMenu(jobName, "job") end)
    elseif framezero.IsStarted("esx_society") then
        TriggerEvent("esx_society:openBossMenu", jobName, function(_, menu)
            if menu and menu.close then menu.close() end
        end, { wash = false })
        return true
    end
    return false
end
