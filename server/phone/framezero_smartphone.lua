--[[
    FRAMEZERO BRIDGE - FRAMEZERO SMARTPHONE / FRAMEZERO SMARTPHONE

    [PT] Adaptador oficial do framezero_smartphone (servidor).
    [EN] Official adapter for framezero_smartphone (server).
]]

local safe = framezero.SafeCall
local function res()
    return exports["framezero_smartphone"]
end

framezero.RegisterAdapter("phone", "framezero_smartphone", {
    priority = 42,
    detect = function() return framezero.IsStarted("framezero_smartphone") end,
    init = function() return true end,

    getNumber = function(src)
        return safe(function()
            local r = res()
            if r.GetEquippedPhoneNumber then return r:GetEquippedPhoneNumber(src) end
            if r.getPhoneNumber then return r:getPhoneNumber(src) end
            return nil
        end, nil)
    end,

    hasPhone = function(src)
        return safe(function()
            local r = res()
            if r.hasPhone then return r:hasPhone(src) ~= nil end
            return false
        end, false)
    end,

    getContacts = function(src)
        return safe(function()
            local r = res()
            if r.GetContacts then return r:GetContacts(src) end
            return nil
        end, nil)
    end,

    isFlightMode = function(src)
        return safe(function()
            return res():IsFlightMode(src) == true
        end, false)
    end,

    sendLocation = function(number, x, y, opts, src)
        return safe(function()
            return res():SendLocation(number, x, y, opts, src) == true
        end, false)
    end,

    emergencyAlert = function(src, data)
        return safe(function()
            return res():EmergencyAlert(src, data) == true
        end, false)
    end,

    notifyEveryone = function(data, save)
        return safe(function()
            return res():NotifyEveryone(data, save) == true
        end, false)
    end,

    getSourceByNumber = function(number)
        return safe(function()
            local r = res()
            if r.GetSourceFromNumber then return r:GetSourceFromNumber(tostring(number or "")) end
            return nil
        end, nil)
    end,

    isInCall = function(src)
        return safe(function()
            local r = res()
            if r.IsInCall then return r:IsInCall(src) == true end
            return false
        end, false)
    end,

    sendMail = function(number, data, src)
        return safe(function()
            local r = res()
            local target = tostring(number or "")
            if target == "" and src then
                target = tostring(r.GetEquippedPhoneNumber and r:GetEquippedPhoneNumber(src) or "")
            end
            if r.SendMail then
                return r:SendMail({
                    to = target,
                    sender = data.sender or Config.PhoneSender or "FrameZero",
                    subject = data.subject or "FrameZero",
                    body = data.message or "",
                    message = data.message or "",
                }) ~= false
            end
            return false
        end, false)
    end,

    sendMessage = function(number, message, sender, src)
        return safe(function()
            local r = res()
            local targetNum = number
            if (not targetNum or targetNum == "") and src and r.GetEquippedPhoneNumber then
                targetNum = r:GetEquippedPhoneNumber(src)
            end
            if not targetNum or targetNum == "" then return false end
            if r.SendMessage then
                return r:SendMessage(tostring(sender or Config.PhoneSender or "FrameZero"), tostring(targetNum), tostring(message or "")) ~= false
            end
            return false
        end, false)
    end,

    notify = function(src, data)
        return safe(function()
            local r = res()
            if r.SendNotification then
                r:SendNotification(src, {
                    app = data.app or data.appId or "settings",
                    title = data.title or "FrameZero",
                    body = data.content or data.message or data.body or "",
                    image = data.image or data.thumbnail,
                })
                return true
            end
            return false
        end, false)
    end,
})
