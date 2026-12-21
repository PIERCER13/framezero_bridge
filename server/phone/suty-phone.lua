--[[
    FRAMEZERO BRIDGE - CELULAR SUTY-PHONE / SUTY-PHONE

    [PT] Adaptador do suty-phone (servidor).
    [EN] Adapter for suty-phone (server).
]]
local function safe(fn, fb)
    local ok, res = pcall(fn)
    if ok and res ~= nil then return res end
    return fb
end

local function res()
    return exports["suty-phone"]
end

framezero.RegisterAdapter("phone", "suty-phone", {
    priority = 35,
    detect = function() return framezero.IsStarted("suty-phone") end,
    init = function() return true end,

    getNumber = function(src)
        return safe(function()
            local r = res()
            if r.GetPhoneNumber then return r:GetPhoneNumber(src) end
            if r.getPhoneNumber then return r:getPhoneNumber(src) end
            if r.GetEquippedPhoneNumber then return r:GetEquippedPhoneNumber(src) end
            return nil
        end, nil)
    end,

    isInCall = function(src)
        return safe(function()
            local r = res()
            if r.IsInCall then return r:IsInCall(src) == true end
            if r.isInCall then return r:isInCall(src) == true end
            return false
        end, false)
    end,

    sendMail = function(target, data)
        return safe(function()
            local r = res()
            if r.SendMail then
                return r:SendMail({
                    to = target,
                    subject = data.subject or "FrameZero",
                    message = data.message or "",
                    body = data.message or "",
                    sender = data.sender or "FrameZero",
                }) ~= false
            end
            return false
        end, false)
    end,

    sendMessage = function(number, message, sender, src)
        return safe(function()
            local r = res()
            local targetNum = number
            if (not targetNum or targetNum == "") and src then
                targetNum = (r.GetPhoneNumber and r:GetPhoneNumber(src)) or (r.getPhoneNumber and r:getPhoneNumber(src))
            end
            if not targetNum or targetNum == "" then return false end
            if r.SendMessage then
                return r:SendMessage(sender or "0800", tostring(targetNum), tostring(message or "")) ~= false
            end
            return false
        end, false)
    end,

    notify = function(src, data)
        return safe(function()
            local r = res()
            if r.SendNotification then
                r:SendNotification(src, {
                    app = data.app or "settings",
                    title = data.title or "FrameZero",
                    content = data.message or "",
                })
                return true
            end
            return false
        end, false)
    end,
})
