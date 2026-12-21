--[[
    FRAMEZERO BRIDGE - CELULAR YSERIES / YSERIES

    [PT] Adaptador do yseries e do yflip-phone.
    [EN] Adapter for yseries and yflip-phone.
]]

local function safe(fn, fb)
    local ok, r = pcall(fn)
    if ok and r ~= nil then return r end
    return fb
end

local isFlip = function() return framezero.IsStarted("yflip-phone") end
local getYRes = function()
    if framezero.IsStarted("yseries") then return "yseries" end
    if framezero.IsStarted("yphone") then return "yphone" end
    return "yflip-phone"
end

framezero.RegisterAdapter("phone", "yseries", {
    priority = 24,
    detect = function()
        return framezero.IsStarted("yseries") or framezero.IsStarted("yphone") or framezero.IsStarted("yflip-phone")
    end,
    init = function() return true end,

    getNumber = function(src)
        return safe(function()
            if isFlip() then
                local id = framezero.API.GetPlayerId(src)
                return exports["yflip-phone"]:GetPhoneNumberByIdentifier(id)
            end
            local res = getYRes()
            if exports[res] and exports[res].GetPhoneNumberBySourceId then
                return exports[res]:GetPhoneNumberBySourceId(src)
            end
            if exports[res] and exports[res].GetPhoneNumber then
                return exports[res]:GetPhoneNumber(src)
            end
            return nil
        end, nil)
    end,

    getSourceByNumber = function(number)
        return safe(function()
            local res = getYRes()
            if exports[res] and exports[res].GetPlayerSourceIdByPhoneNumber then
                return exports[res]:GetPlayerSourceIdByPhoneNumber(tostring(number or ""))
            end
            return nil
        end, nil)
    end,

    notify = function(src, data)
        return safe(function()
            local res = getYRes()
            if exports[res] and exports[res].SendNotification then
                exports[res]:SendNotification({
                    app = data.app or data.appId or "settings",
                    title = data.title or "FrameZero",
                    text = data.content or data.message or data.body or "",
                }, "source", src)
                return true
            end
            return false
        end, false)
    end,

    sendMail = function(number, data, src)
        return safe(function()
            if isFlip() then
                exports["yflip-phone"]:SendMail({
                    title = data.subject or "Notificação",
                    sender = "system",
                    senderDisplayName = data.sender or Config.PhoneSender or "FrameZero",
                    content = data.message,
                }, "phoneNumber", number)
                return true
            end
            local res = getYRes()
            if exports[res] and exports[res].SendMail then
                local mail = {
                    title = data.subject or "Notificação",
                    sender = "system@framezero.local",
                    senderDisplayName = data.sender or Config.PhoneSender or "FrameZero",
                    content = data.message,
                    actions = {},
                    attachments = {},
                }
                if src then
                    exports[res]:SendMail(mail, "source", src)
                else
                    exports[res]:SendMail(mail, "phoneNumber", number)
                end
                return true
            end
            return false
        end, false)
    end,
})
