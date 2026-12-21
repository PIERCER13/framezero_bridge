--[[
    FRAMEZERO BRIDGE - CELULAR LB-PHONE / LB-PHONE

    [PT] Adaptador do lb-phone. Documentação: https://docs.lbphone.com/
    [EN] Adapter for lb-phone. Docs: https://docs.lbphone.com/
]]

local safe = framezero.SafeCall
local lb = function() return exports["lb-phone"] end

framezero.RegisterAdapter("phone", "lb-phone", {
    priority = 30,
    detect = function() return framezero.IsRealStarted("lb-phone", "framezero_smartphone") end,
    init = function() return true end,

    -- Número do telefone que o jogador está usando no momento.
    -- Phone number the player is currently using.
    getNumber = function(src)
        return safe(function() return lb():GetEquippedPhoneNumber(src) end, nil)
    end,

    getSourceByNumber = function(number)
        return safe(function() return lb():GetSourceFromNumber(tostring(number or "")) end, nil)
    end,

    isInCall = function(src)
        return safe(function() return lb():IsInCall(src) == true end, false)
    end,

    -- E-mail no app Mail. data = { subject, message, sender }
    -- E-mail in the Mail app. data = { subject, message, sender }
    sendMail = function(number, data)
        return safe(function()
            local target = tostring(number or "")
            if target == "" then return false end
            if not target:find("@", 1, true) and lb().GetEmailAddress then
                local addr = lb():GetEmailAddress(target)
                if type(addr) == "string" and addr ~= "" then
                    target = addr
                end
            end
            local id = lb():SendMail({
                to      = target,
                sender  = data.sender or Config.PhoneSender or "FrameZero",
                subject = data.subject or "FrameZero",
                content = data.message or "",
            })
            return id ~= nil and id ~= false
        end, false)
    end,

    sendMessage = function(number, message, sender, src)
        return safe(function()
            local targetNum = number
            if (not targetNum or targetNum == "") and src then
                targetNum = lb():GetEquippedPhoneNumber(src)
            end
            if not targetNum or targetNum == "" then return false end
            local res = lb():SendMessage(tostring(sender or Config.PhoneSender or "FrameZero"), tostring(targetNum), tostring(message or ""))
            return res ~= nil and res ~= false
        end, false)
    end,

    sendLocation = function(number, x, y, opts, src)
        return safe(function()
            local targetNum = number
            if (not targetNum or targetNum == "") and src then
                targetNum = lb():GetEquippedPhoneNumber(src)
            end
            if not targetNum or targetNum == "" then return false end
            local senderLabel = (type(opts) == "table" and (opts.sender or opts.senderNumber)) or Config.PhoneSender or "FrameZero"
            local res = lb():SendCoords(tostring(senderLabel), tostring(targetNum), vector2(tonumber(x) + 0.0, tonumber(y) + 0.0))
            return res ~= false
        end, false)
    end,

    notify = function(src, data)
        return safe(function()
            local body = data.content or data.message or data.body or ""
            local res = lb():SendNotification(tonumber(src) or src, {
                app       = data.app or data.appId or "Settings",
                title     = data.title or "FrameZero",
                content   = body,
                thumbnail = data.thumbnail or data.image,
            })
            return res ~= false
        end, false)
    end,

    emergencyAlert = function(src, data)
        return safe(function()
            lb():EmergencyNotification(tonumber(src) or src, {
                title   = data.title or "Emergency",
                content = data.content or data.message or data.body or "",
                icon    = data.image or data.icon,
            })
            return true
        end, false)
    end,
})
