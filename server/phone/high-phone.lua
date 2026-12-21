--[[
    FRAMEZERO BRIDGE - CELULAR HIGH-PHONE / HIGH-PHONE

    [PT] Adaptador do high-phone.
    [EN] Adapter for high-phone.
]]

local function safe(fn, fb)
    local ok, r = pcall(fn)
    if ok and r ~= nil then return r end
    return fb
end

framezero.RegisterAdapter("phone", "high-phone", {
    priority = 22,
    detect = function() return framezero.IsStarted("high-phone") end,
    init = function() return true end,

    getNumber = function(src)
        return safe(function()
            if exports["high-phone"] and exports["high-phone"].getPlayerPhoneNumber then
                return exports["high-phone"]:getPlayerPhoneNumber(src)
            end
            return nil
        end, nil)
    end,

    notify = function(src, data)
        return safe(function()
            local cid = framezero.API.GetPlayerId(src)
            if cid and exports["high-phone"] and exports["high-phone"].sendNotification then
                exports["high-phone"]:sendNotification(cid, data.app or data.appId or "settings", data.title or "FrameZero", data.content or data.message or data.body or "")
                return true
            end
            return false
        end, false)
    end,

    sendMail = function(_number, data, src)
        return safe(function()
            local account = src and exports["high-phone"]:getPlayerMailAccount(src)
            if account and account.address then
                exports["high-phone"]:sendMail({
                    sender = data.sender or Config.PhoneSender or "FrameZero",
                    recipients = { account.address },
                    subject = data.subject or "Notificação",
                    content = data.message,
                    attachments = {},
                })
                return true
            end
            return false
        end, false)
    end,
})
