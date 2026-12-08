local function safe(fn, fb)
    local ok, r = pcall(fn)
    if ok and r ~= nil then return r end
    return fb
end

local function phoneRes()
    if framezero.IsStarted("framezero_phone") then return "framezero_phone" end
    if framezero.IsStarted("sd-phone") then return "sd-phone" end
    return nil
end

framezero.RegisterAdapter("phone", "framezero_phone", {
    priority = 40,
    detect = function() return phoneRes() ~= nil end,
    init = function() return true end,

    getNumber = function(src)
        local res = phoneRes()
        if not res then return nil end
        return safe(function() return exports[res]:getPhoneNumber(src) end, nil)
    end,

    isInCall = function(src)
        local res = phoneRes()
        if not res then return false end
        return safe(function() return exports[res]:isInCall(src) == true end, false)
    end,

    sendMail = function(number, data)
        local res = phoneRes()
        if not res then return false end
        return safe(function()
            local target = tostring(number or "")
            if target == "" then return false end
            if not target:find("@", 1, true) then
                local cid = exports[res]:getIdentifierByNumber(target)
                local emails = cid and exports[res]:getMailAddresses(cid) or nil
                if type(emails) ~= "table" or #emails == 0 then return false end
                target = emails
            end
            local result = exports[res]:sendMail({
                to = target,
                subject = data.subject or "FrameZero",
                body = data.message or "",
                from = { name = data.sender or "FrameZero" },
            })
            return type(result) == "table" and (result.success == true or (result.delivered or 0) > 0)
        end, false)
    end,

    sendMessage = function(number, message, sender, src)
        local res = phoneRes()
        if not res then return false end
        return safe(function()
            local targetNum = number
            if (not targetNum or targetNum == "") and src then
                targetNum = exports[res]:getPhoneNumber(src)
            end
            if not targetNum or targetNum == "" then return false end
            local fromLabel = tostring(sender or "FrameZero")
            return exports[res]:sendSystemMessage("0800", fromLabel, tostring(targetNum), tostring(message or "")) == true
        end, false)
    end,

    notify = function(src, data)
        local res = phoneRes()
        if not res then return false end
        return safe(function()
            local title = data.title and data.title ~= "" and data.title or (data.app or "FrameZero")
            return exports[res]:notify(src, {
                app = data.app or "FrameZero",
                title = title,
                body = data.content or "",
            }) == true
        end, false)
    end,
})
