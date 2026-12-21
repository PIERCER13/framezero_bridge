--[[
    FRAMEZERO BRIDGE - PROVIDERS DE LOG / LOG PROVIDERS

    [PT] Providers extras de log: FiveManage, Datadog e Loki, configurados por convars framezero_*.
    [EN] Extra log providers: FiveManage, Datadog and Loki, configured through framezero_* convars.
]]

framezero = framezero or {}
framezero.Logger = framezero.Logger or {}

local function postJson(url, headers, payload)
    if type(url) ~= "string" or url == "" then return false end
    PerformHttpRequest(url, function() end, "POST", json.encode(payload), headers or { ["Content-Type"] = "application/json" })
    return true
end

function framezero.Logger.Fivemanage(event, message, metadata)
    local key = GetConvar("framezero_fivemanage_key", "")
    if key == "" then return false end
    return postJson("https://api.fivemanage.com/api/logs", {
        ["Content-Type"] = "application/json",
        ["Authorization"] = key,
    }, {
        level = "info",
        message = tostring(message or event),
        resource = GetInvokingResource() or framezero.Resource,
        metadata = metadata or {},
    })
end

function framezero.Logger.Datadog(event, message, tags)
    local key = GetConvar("framezero_datadog_key", "")
    if key == "" then return false end
    local site = GetConvar("framezero_datadog_site", "datadoghq.com")
    return postJson(("https://http-intake.logs.%s/api/v2/logs"):format(site), {
        ["Content-Type"] = "application/json",
        ["DD-API-KEY"] = key,
    }, {
        service = GetInvokingResource() or framezero.Resource,
        title = tostring(event or "log"),
        message = tostring(message or ""),
        ddtags = table.concat(tags or {}, ","),
    })
end

function framezero.Logger.Loki(event, message, labels)
    local url = GetConvar("framezero_loki_url", "")
    if url == "" then return false end
    local ns = ("%d000000000"):format(os.time())
    labels = type(labels) == "table" and labels or {}
    labels.resource = labels.resource or (GetInvokingResource() or framezero.Resource)
    labels.event = tostring(event or "log")
    return postJson(url .. "/loki/api/v1/push", { ["Content-Type"] = "application/json" }, {
        streams = {
            {
                stream = labels,
                values = { { ns, tostring(message or "") } },
            },
        },
    })
end
