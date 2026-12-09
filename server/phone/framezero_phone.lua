local safe = framezero.SafeCall
local fz = function() return exports["framezero_phone"] end

framezero.RegisterAdapter("phone", "framezero_phone", {
    priority = 40,
    detect = function() return framezero.IsStarted("framezero_phone") end,
    init = function() return true end,

    getNumber = function(src)
        return safe(function() return fz():getPhoneNumber(src) end, nil)
    end,

    getSourceByNumber = function(number)
        return safe(function() return fz():getSourceByNumber(tostring(number or "")) end, nil)
    end,

    isInCall = function(src)
        return safe(function() return fz():isInCall(src) == true end, false)
    end,

    sendMail = function(number, data)
        return safe(function()
            local target = tostring(number or "")
            if target == "" then return false end
            if not target:find("@", 1, true) then
                local cid = fz():getIdentifierByNumber(target)
                local emails = cid and fz():getMailAddresses(cid) or nil
                if type(emails) ~= "table" or #emails == 0 then return false end
                target = emails
            end
            local result = fz():sendMail({
                to = target,
                subject = data.subject or "FrameZero",
                body = data.message or "",
                from = { name = data.sender or "FrameZero" },
            })
            return type(result) == "table" and (result.success == true or (result.delivered or 0) > 0)
        end, false)
    end,

    sendMessage = function(number, message, sender, src)
        return safe(function()
            local targetNum = number
            if (not targetNum or targetNum == "") and src then
                targetNum = fz():getPhoneNumber(src)
            end
            if not targetNum or targetNum == "" then return false end
            local fromLabel = tostring(sender or "FrameZero")
            return fz():sendSystemMessage("0800", fromLabel, tostring(targetNum), tostring(message or "")) == true
        end, false)
    end,

    sendLocation = function(number, x, y, opts, src)
        return safe(function()
            local targetNum = number
            if (not targetNum or targetNum == "") and src then
                targetNum = fz():getPhoneNumber(src)
            end
            if not targetNum or targetNum == "" then return false end
            local senderNum = (type(opts) == "table" and opts.senderNumber) or "0800"
            local senderName = (type(opts) == "table" and opts.sender) or Config.PhoneSender or "FrameZero"
            return fz():sendLocation(tostring(senderNum), tostring(senderName), tostring(targetNum), tonumber(x), tonumber(y), type(opts) == "table" and opts or nil) == true
        end, false)
    end,

    notify = function(src, data)
        return safe(function()
            local app = data.appId or data.app or "FrameZero"
            local title = data.title and data.title ~= "" and data.title or app
            local body = data.content or data.message or data.body or ""
            return fz():notify(src, {
                app = data.app or app,
                appId = data.appId,
                title = title,
                body = body,
                image = data.image or data.thumbnail,
            }) == true
        end, false)
    end,

    getContacts = function(src)
        return safe(function()
            local e = fz()
            if e.getContacts then return e:getContacts(src) end
            return nil
        end, nil)
    end,

    isFlightMode = function(src)
        return safe(function()
            local e = fz()
            if e.isFlightMode then return e:isFlightMode(src) == true end
            if e.isAirplaneMode then return e:isAirplaneMode(src) == true end
            return false
        end, false)
    end,

    hasPhone = function(src)
        return safe(function()
            local e = fz()
            if e.hasPhone then return e:hasPhone(src) == true end
            if e.getPhoneNumber then return e:getPhoneNumber(src) ~= nil end
            return false
        end, false)
    end,

    emergencyAlert = function(src, data)
        return safe(function()
            local title = data.title and data.title ~= "" and data.title or "Alerta"
            local body = data.content or data.message or data.body or ""
            return fz():emergencyAlert(src, {
                app = data.app,
                appId = data.appId or data.app,
                title = title,
                body = body,
                image = data.image or data.thumbnail,
            }) == true
        end, false)
    end,
})
