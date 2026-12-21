--[[
    FRAMEZERO BRIDGE - SD-PHONE E SD-TABLET / SD-PHONE & SD-TABLET

    [PT] Compatibilidade com o ecossistema SD (sd-phone e sd-tablet, Samuels Development).
    [EN] Compatibility with the SD ecosystem (sd-phone and sd-tablet, Samuels Development).
]]

local safe = framezero.SafeCall
local sd = function() return exports["sd-phone"] end

framezero.RegisterAdapter("phone", "sd-phone", {
    priority = 38,
    detect = function() return framezero.IsStarted("sd-phone") end,
    init = function() return true end,

    getNumber = function(src)
        return safe(function() return sd():getPhoneNumber(src) end, nil)
    end,

    getSourceByNumber = function(number)
        return safe(function()
            local e = sd()
            if e.getSourceByNumber then return e:getSourceByNumber(tostring(number or "")) end
            local cid = e.getIdentifierByNumber and e:getIdentifierByNumber(tostring(number or ""))
            return cid and framezero.API.GetSource(cid) or nil
        end, nil)
    end,

    isInCall = function(src)
        return safe(function() return sd():isInCall(src) == true end, false)
    end,

    sendMail = function(number, data)
        return safe(function()
            local target = tostring(number or "")
            if target == "" then return false end
            if not target:find("@", 1, true) then
                local cid = sd():getIdentifierByNumber(target)
                local emails = cid and sd():getMailAddresses(cid) or nil
                if type(emails) ~= "table" or #emails == 0 then return false end
                target = emails
            end
            local result = sd():sendMail({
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
                targetNum = sd():getPhoneNumber(src)
            end
            if not targetNum or targetNum == "" then return false end
            local fromLabel = tostring(sender or "FrameZero")
            return sd():sendSystemMessage("0800", fromLabel, tostring(targetNum), tostring(message or "")) == true
        end, false)
    end,

    sendLocation = function(number, x, y, opts, src)
        return safe(function()
            local e = sd()
            if not e.sendLocation then return false end
            local targetNum = number
            if (not targetNum or targetNum == "") and src then
                targetNum = e:getPhoneNumber(src)
            end
            if not targetNum or targetNum == "" then return false end
            local senderNum = (type(opts) == "table" and opts.senderNumber) or "0800"
            local senderName = (type(opts) == "table" and opts.sender) or Config.PhoneSender or "FrameZero"
            return e:sendLocation(tostring(senderNum), tostring(senderName), tostring(targetNum), tonumber(x), tonumber(y), type(opts) == "table" and opts or nil) == true
        end, false)
    end,

    notify = function(src, data)
        return safe(function()
            local app = data.appId or data.app or "FrameZero"
            local title = data.title and data.title ~= "" and data.title or app
            local body = data.content or data.message or data.body or ""
            return sd():notify(src, {
                app = data.app or app,
                appId = data.appId,
                title = title,
                body = body,
                image = data.image or data.thumbnail,
            }) == true
        end, false)
    end,

    emergencyAlert = function(src, data)
        return safe(function()
            local e = sd()
            local title = data.title and data.title ~= "" and data.title or "Alerta"
            local body = data.content or data.message or data.body or ""
            if e.emergencyAlert then
                return e:emergencyAlert(src, { app = data.app, title = title, body = body, image = data.image or data.thumbnail }) == true
            end
            return e:notify(src, { app = data.app or "FrameZero", title = title, body = body, image = data.image or data.thumbnail }) == true
        end, false)
    end,
})

local function registerSdTablet()
    if not (framezero.Tablet and framezero.Tablet.Register) then return false end
    framezero.Tablet.Register("sd-tablet", {
        priority = 38,
        detect = function() return framezero.IsStarted("sd-tablet") end,
        notify = function(src, data)
            return safe(function()
                local e = exports["sd-tablet"]
                local text = tostring(data.message or data.content or data.body or "")
                local title = tostring(data.title or "FrameZero")
                local appId = data.app or data.appId or "settings"
                if e.showNotification then
                    e:showNotification(src, { appId = appId, title = title, body = text })
                    return true
                elseif e.SendNotification then
                    e:SendNotification(src, { app = appId, title = title, content = text, body = text })
                    return true
                end
                return false
            end, false)
        end,
        dispatch = function(data)
            return safe(function()
                local e = exports["sd-tablet"]
                if e.AddDispatch then return e:AddDispatch(data) end
                if e.addDispatch then return e:addDispatch(data) end
                return nil
            end, nil)
        end,
    })
    return true
end

if not registerSdTablet() then
    CreateThread(function()
        while not registerSdTablet() do Wait(0) end
    end)
end
