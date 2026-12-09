-- Adaptador oficial do framezero_smartphone na framezero_bridge (server-side).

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
