--[[
    FRAMEZERO BRIDGE - DISPATCH (CLIENTE) / DISPATCH (CLIENT)

    [PT] Permite que scripts de assalto, drogas e perseguição acionem a polícia com facilidade nos
         dispatches suportados.
    [EN] Lets robbery, drug and chase scripts alert the police easily across the supported dispatches.
]]
-- Permite que scripts de assalto, drogas, perseguição acionem a polícia com facilidade.
-- Uso: framezero.Dispatch({ code = "10-90", title = "Assalto a Loja", message = "Disparo de alarme", coords = vec3(...) })
-- Lets robbery, drug and chase scripts alert the police easily.
-- Usage: framezero.Dispatch({ code = "10-90", title = "Store Robbery", message = "Alarm triggered", coords = vec3(...) })

framezero = framezero or {}
framezero.Dispatch = framezero.Dispatch or {}

local function getStreetName(coords)
    local streetHash, crossHash = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local street = GetStreetNameFromHashKey(streetHash)
    if crossHash ~= 0 then
        local cross = GetStreetNameFromHashKey(crossHash)
        if cross and cross ~= "" then street = street .. " & " .. cross end
    end
    return street or "Localização Desconhecida"
end

function framezero.ClientDispatch(data)
    data = data or {}
    if Config.Dispatch == "none" then return false end

    local ped = PlayerPedId()
    local coords = data.coords or GetEntityCoords(ped)
    local street = data.street or getStreetName(coords)
    local gender = data.gender or (framezero.API.GetGender and framezero.API.GetGender() or "Desconhecido")

    local payload = {
        code = data.code or "10-90",
        title = data.title or "Ocorrência Policial",
        message = data.message or ("Atividade suspeita em " .. street),
        coords = coords,
        street = street,
        gender = gender,
        jobs = data.jobs or { "police", "sheriff", "cop", "pm", "policia" },
        priority = data.priority or "medium",
        sprite = data.sprite or 161,
        scale = data.scale or 1.0,
        color = data.color or 1,
        blipText = data.blipText or (data.code or "10-90") .. " - " .. (data.title or "Ocorrência"),
        time = data.time or (60 * 1000),
    }

    if Config.Dispatch == "framework" or Config.Dispatch == "framezero_tablet" or Config.Dispatch == "sd-tablet" then
        TriggerServerEvent("framezero_bridge:server:dispatch", payload)
        return true
    end

    if Config.Dispatch == "lb-tablet" then
        if framezero.IsStarted("lb-tablet") and exports["lb-tablet"].AddDispatch then
            local ok = pcall(function()
                exports["lb-tablet"]:AddDispatch({
                    priority    = payload.priority,
                    code        = payload.code,
                    title       = payload.title,
                    description = payload.message,
                    location    = { label = payload.street, coords = payload.coords },
                    time        = math.floor(payload.time / 1000),
                    job         = payload.jobs[1] or "police",
                })
            end)
            if ok then return true end
        end
        TriggerServerEvent("framezero_bridge:server:dispatch", payload)
        return true
    end

    -- 1. cd_dispatch
    if framezero.IsStarted("cd_dispatch") then
        TriggerServerEvent("cd_dispatch:AddNotification", {
            job_table = payload.jobs,
            coords = payload.coords,
            title = payload.title,
            message = payload.message .. " em " .. payload.street,
            flash = 0,
            unique_id = math.random(100000, 999999),
            sound = 1,
            blip = {
                sprite = payload.sprite,
                scale = payload.scale,
                colour = payload.color,
                flashes = false,
                text = payload.blipText,
                time = math.floor(payload.time / 1000),
                radius = 0,
            }
        })
        return true
    end

    -- 2. ps-dispatch
    if framezero.IsStarted("ps-dispatch") then
        TriggerServerEvent("ps-dispatch:server:notify", {
            message = payload.title,
            codeName = payload.code:lower():gsub("%s+", ""),
            code = payload.code,
            icon = "fas fa-shield-alt",
            priority = 2,
            coords = payload.coords,
            gender = payload.gender,
            street = payload.street,
            jobs = payload.jobs,
        })
        return true
    end

    -- 3. qs-dispatch
    if framezero.IsStarted("qs-dispatch") then
        TriggerServerEvent("qs-dispatch:server:CreateDispatchCall", {
            job = payload.jobs,
            callLocation = payload.coords,
            callCode = { code = payload.code, snippet = payload.title },
            message = payload.message .. " em " .. payload.street,
            flashes = true,
            blip = {
                sprite = payload.sprite,
                scale = payload.scale,
                colour = payload.color,
                flashes = true,
                text = payload.blipText,
                time = payload.time,
            }
        })
        return true
    end

    -- 4. linden_outlawalert
    if framezero.IsStarted("linden_outlawalert") then
        TriggerServerEvent("wf-alerts:svNotify", {
            dispatchData = {
                displayCode = payload.code,
                description = payload.title,
                isImportant = 0,
                recipientList = payload.jobs,
                length = tostring(payload.time),
                infoM = "fa-shield-alt",
                info = payload.message,
            },
            caller = "Cidadão",
            coords = payload.coords,
        })
        return true
    end

    -- 4.5 rcore_dispatch
    if framezero.IsStarted("rcore_dispatch") then
        TriggerServerEvent("rcore_dispatch:server:sendAlert", {
            code = payload.code,
            default_priority = "medium",
            coords = payload.coords,
            job = payload.jobs,
            text = payload.title .. " - " .. payload.message .. " (" .. payload.street .. ")",
            type = "alerts",
            blip_time = math.floor((payload.time or 30000) / 1000),
            blip = {
                sprite = payload.sprite,
                colour = payload.color,
                scale = payload.scale,
                text = payload.blipText,
                flashes = false,
            }
        })
        return true
    end

    -- 4.6 origen_police
    if framezero.IsStarted("origen_police") then
        TriggerServerEvent("SendAlert:police", {
            coords = payload.coords,
            title = payload.title,
            type = payload.code,
            message = payload.message .. " em " .. payload.street,
            job = payload.jobs,
        })
        return true
    end

    -- 4.7 tk_dispatch
    if framezero.IsStarted("tk_dispatch") and exports["tk_dispatch"].addCall then
        pcall(function()
            exports["tk_dispatch"]:addCall({
                title = payload.title,
                code = payload.code,
                priority = "Priority 2",
                coords = payload.coords,
                message = payload.message,
                jobs = payload.jobs,
            })
        end)
        return true
    end

    -- 4.8 core_dispatch
    if framezero.IsStarted("core_dispatch") and exports["core_dispatch"].addCall then
        pcall(function()
            exports["core_dispatch"]:addCall(
                payload.code,
                payload.title,
                { { icon = "fa-shield-alt", info = payload.message } },
                { payload.coords.x, payload.coords.y, payload.coords.z },
                payload.jobs[1] or "police",
                payload.time or 30000,
                payload.sprite or 161,
                payload.color or 1
            )
        end)
        return true
    end

    -- 4.9 codem-dispatch
    if framezero.IsStarted("codem-dispatch") then
        pcall(function()
            exports["codem-dispatch"]:CustomDispatch({
                type = payload.code,
                header = payload.title,
                text = payload.message .. " em " .. payload.street,
                code = payload.code,
                coords = payload.coords,
            })
        end)
        return true
    end

    -- 4.10 cd_dispatch3d
    if framezero.IsStarted("cd_dispatch3d") then
        TriggerServerEvent("cd_dispatch3d:AddNotification", {
            job_table = payload.jobs,
            coords = payload.coords,
            title = payload.title,
            message = payload.message .. " em " .. payload.street,
            flash = 0,
            unique_id = math.random(100000, 999999),
            sound = 1,
            blip = { sprite = payload.sprite, scale = payload.scale, colour = payload.color, flashes = false, text = payload.blipText, time = math.floor(payload.time / 1000), radius = 0 },
        })
        return true
    end

    -- 4.10b dots-dispatch (export sendDispatch) e sd_dispatch (export CreateAlert), conforme as docs oficiais
    -- 4.10b dots-dispatch (sendDispatch export) and sd_dispatch (CreateAlert export), as in the official docs
    if framezero.IsStarted("dots-dispatch") and exports["dots-dispatch"].sendDispatch then
        local ok = pcall(function()
            exports["dots-dispatch"]:sendDispatch({
                jobs = payload.jobs,
                title = payload.title,
                code = payload.code,
                message = payload.message,
                coords = vector3(payload.coords.x, payload.coords.y, payload.coords.z or 0.0),
                blipData = { sprite = payload.sprite or 161, color = payload.color or 1, size = 1.0 },
            })
        end)
        if ok then return true end
    end
    if framezero.IsStarted("sd_dispatch") and exports["sd_dispatch"].CreateAlert then
        local ok = pcall(function()
            exports["sd_dispatch"]:CreateAlert({
                coords = vector3(payload.coords.x, payload.coords.y, payload.coords.z or 0.0),
                title = payload.title,
                code = payload.code,
                description = payload.message,
                jobs = payload.jobs,
            })
        end)
        if ok then return true end
    end

    -- 4.10c nn_dispatch (SendAlert) e kq_link (SendDispatchMessage), conforme as docs oficiais
    -- 4.10c nn_dispatch (SendAlert) and kq_link (SendDispatchMessage), as in the official docs
    if framezero.IsStarted("nn_dispatch") and exports["nn_dispatch"].SendAlert then
        local ok = pcall(function()
            exports["nn_dispatch"]:SendAlert({
                title = payload.title,
                message = payload.message,
                code = payload.code,
                jobs = payload.jobs,
                coords = vector3(payload.coords.x, payload.coords.y, payload.coords.z or 0.0),
                blip = { sprite = payload.sprite or 161, colour = payload.color or 1 },
            })
        end)
        if ok then return true end
    end
    if framezero.IsStarted("kq_link") and exports["kq_link"].SendDispatchMessage then
        local ok = pcall(function()
            exports["kq_link"]:SendDispatchMessage({
                coords = vector3(payload.coords.x, payload.coords.y, payload.coords.z or 0.0),
                jobs = payload.jobs,
                message = payload.title or payload.message,
                description = payload.message,
                code = payload.code,
                blip = { sprite = payload.sprite or 161, color = payload.color or 1, scale = 1.0 },
            })
        end)
        if ok then return true end
    end

    -- 4.11 fd_dispatch / kartik-mdt / redutzu-mdt / wasabi_mdt / bub_mdt
    if framezero.IsStarted("fd_dispatch") then
        TriggerServerEvent("fd_dispatch:server:addAlert", payload)
        return true
    end
    if framezero.IsStarted("kartik-mdt") and exports["kartik-mdt"].CustomAlert then
        pcall(function() exports["kartik-mdt"]:CustomAlert({ title = payload.title, code = payload.code, coords = payload.coords, description = payload.message }) end)
        return true
    end
    if framezero.IsStarted("redutzu-mdt") then
        TriggerServerEvent("redutzu-mdt:server:addDispatchToMDT", { code = payload.code, title = payload.title, duration = payload.time, coords = payload.coords })
        return true
    end
    if framezero.IsStarted("wasabi_mdt") and exports["wasabi_mdt"].CreateDispatch then
        pcall(function() exports["wasabi_mdt"]:CreateDispatch({ title = payload.title, code = payload.code, description = payload.message, coords = payload.coords }) end)
        return true
    end
    if framezero.IsStarted("bub_mdt") and exports["bub_mdt"].CustomAlert then
        pcall(function() exports["bub_mdt"]:CustomAlert({ title = payload.title, code = payload.code, coords = payload.coords, description = payload.message }) end)
        return true
    end

    -- 4.12 codem-dispatchv2 / dusa_dispatch / emergencydispatch / l2s-dispatch / piotreq_gpt
    if framezero.IsStarted("codem-dispatchv2") then
        pcall(function() exports["codem-dispatchv2"]:CustomDispatch({ type = payload.code, header = payload.title, text = payload.message, code = payload.code, coords = payload.coords }) end)
        return true
    end
    if framezero.IsStarted("dusa_dispatch") then
        pcall(function() exports["dusa_dispatch"]:CustomDispatch({ title = payload.title, code = payload.code, message = payload.message, coords = payload.coords }) end)
        return true
    end
    if framezero.IsStarted("emergencydispatch") then
        TriggerServerEvent("emergencydispatch:emergencycall:new", payload.jobs[1] or "police", payload.title .. " - " .. payload.message, payload.coords, true)
        return true
    end
    if framezero.IsStarted("l2s-dispatch") then
        TriggerServerEvent("l2s-dispatch:server:AddNotification", { departments = payload.jobs, title = payload.title, message = payload.message, coords = payload.coords, code = payload.code })
        return true
    end
    if framezero.IsStarted("piotreq_gpt") then
        TriggerServerEvent("piotreq_gpt:server:addAlert", { title = payload.title, code = payload.code, message = payload.message, coords = payload.coords })
        return true
    end

    -- 5. Fallback geral pelo servidor da bridge / 5. General fallback through the bridge server
    TriggerServerEvent("framezero_bridge:server:dispatch", payload)
    return true
end

RegisterNetEvent("framezero_bridge:client:dispatchBlip", function(data)
    if not data or not data.coords then return end
    PlaySoundFrontend(-1, "Event_Message_Purple", "GTAO_FM_Events_Soundset", false)

    local blip = AddBlipForCoord(data.coords.x, data.coords.y, data.coords.z)
    SetBlipSprite(blip, data.sprite or 161)
    SetBlipScale(blip, data.scale or 1.0)
    SetBlipColour(blip, data.color or 1)
    SetBlipAsShortRange(blip, false)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(data.blipText or "10-90 - Ocorrência")
    EndTextCommandSetBlipName(blip)

    local radiusBlip = AddBlipForRadius(data.coords.x, data.coords.y, data.coords.z, 60.0)
    SetBlipColour(radiusBlip, data.color or 1)
    SetBlipAlpha(radiusBlip, 128)

    SetTimeout(data.time or 30000, function()
        if DoesBlipExist(blip) then RemoveBlip(blip) end
        if DoesBlipExist(radiusBlip) then RemoveBlip(radiusBlip) end
    end)
end)
