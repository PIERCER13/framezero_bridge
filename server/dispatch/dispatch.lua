--[[
    FRAMEZERO BRIDGE - DISPATCH (SERVIDOR) / DISPATCH (SERVER)

    [PT] Atende chamadas diretas de scripts no servidor ou repassa alertas do fallback do cliente.
    [EN] Serves direct script calls on the server or relays alerts from the client fallback.
]]

framezero = framezero or {}
framezero.Dispatch = framezero.Dispatch or {}

local function notifyPolice(data)
    local players = framezero.API.GetPlayers()
    local policePerms = {
        "police.permissao",
        "policia.permissao",
        "cop.permissao",
        "police",
        "policia",
        "pm",
        "sheriff",
    }

    local text = ("^3[%s]^0 %s - %s (%s)"):format(data.code or "10-90", data.title or "Ocorrência", data.message or "", data.street or "")

    for _, src in ipairs(players) do
        local isPolice = false
        for _, perm in ipairs(policePerms) do
            if framezero.API.HasPermission(src, perm) then
                isPolice = true
                break
            end
        end

        if not isPolice then
            local job = framezero.API.GetJob(src)
            if job and (job.name == "police" or job.name == "policia" or job.name == "sheriff") then
                isPolice = true
            end
        end

        if isPolice then
            framezero.API.Notify(src, "warning", text, 10000)
            TriggerClientEvent("framezero_bridge:client:dispatchBlip", src, data)
        end
    end
end

local function cleanText(value, max)
    if type(value) ~= "string" then return nil end
    return value:sub(1, max)
end

-- Entrada do jogador: limita a frequência e só repassa campos conhecidos, com tipo e tamanho validados.
-- Player input: limits the frequency and only forwards known fields, with validated type and size.
RegisterNetEvent("framezero_bridge:server:dispatch", function(data)
    local src = source
    if type(data) ~= "table" then return end
    if not framezero.RateLimit.Allow(src, "dispatch", 1, 5000) then return end

    local clean = {
        code    = cleanText(data.code, 16),
        title   = cleanText(data.title, 64),
        message = cleanText(data.message, 200),
        street  = cleanText(data.street, 96),
    }
    if type(data.coords) == "table" or type(data.coords) == "vector3" then
        local x, y, z = tonumber(data.coords.x), tonumber(data.coords.y), tonumber(data.coords.z)
        if x and y then clean.coords = { x = x, y = y, z = z or 0.0 } end
    end
    notifyPolice(clean)
end)

function framezero.Dispatch.Send(data)
    if type(data) ~= "table" then return false end
    if Config.Dispatch == "none" then return false end

    local handled, tabletRes = false, nil
    if framezero.Tablet and framezero.Tablet.Dispatch then
        handled, tabletRes = framezero.Tablet.Dispatch(data)
    elseif framezero.IsStarted("lb-tablet") and exports["lb-tablet"].AddDispatch then
        local ok = pcall(function()
            exports["lb-tablet"]:AddDispatch({
                priority = data.priority or "medium",
                code = data.code or "10-90",
                title = data.title or "Ocorrencia",
                description = data.message or "",
                location = { label = data.street or "", coords = data.coords },
                time = math.floor((data.time or 30000) / 1000),
                job = (type(data.jobs) == "table" and data.jobs[1]) or "police",
            })
        end)
        handled, tabletRes = ok, ok and "lb-tablet" or nil
    end

    -- framezero_tablet:AddDispatch já envia notificação + blip via client alert; não duplicar no fallback
    -- framezero_tablet:AddDispatch already sends a notification + blip through the client alert; do not duplicate it in the fallback
    if handled and (tabletRes == "framezero_tablet" or Config.Dispatch == "lb-tablet" or Config.Dispatch == "framezero_tablet") then
        return true
    end

    notifyPolice(data)
    return true
end
