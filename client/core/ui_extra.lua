--[[
    FRAMEZERO BRIDGE - INTERFACE COMPLEMENTAR / EXTRA UI

    [PT] ContextMenu, InputDialog multicampo, AlertDialog e TextUI. Providers: ox_lib, jg-textui,
         okokTextUI, cd_drawtextui, lation_ui, qb-menu, qb-input e envi-interact.
    [EN] ContextMenu, multi-field InputDialog, AlertDialog and TextUI. Providers: ox_lib, jg-textui,
         okokTextUI, cd_drawtextui, lation_ui, qb-menu, qb-input and envi-interact.
]]

framezero = framezero or {}
framezero.UIExtra = framezero.UIExtra or {}

local function activeTextUI()
    local forced = framezero.GetProviderOverride("client", "textui") or Config.TextUI or "auto"
    if forced == "framezero" then return "framezero" end
    for _, res in ipairs({ "ox_lib", "jg-textui", "okokTextUI", "cd_drawtextui", "lation_ui" }) do
        if not framezero.IsProviderDisabled("client", "textui", res) then
            if (forced == "auto" or forced == res) and framezero.IsStarted(res) then
                return res
            end
        end
    end
    return "framezero"
end

function framezero.UIExtra.ShowTextUI(text, opts)
    opts = type(opts) == "table" and opts or {}
    local mode = activeTextUI()
    if mode == "ox_lib" then
        return pcall(function() exports.ox_lib:showTextUI(text, opts) end)
    elseif mode == "jg-textui" then
        return pcall(function() exports["jg-textui"]:DrawText(text) end)
    elseif mode == "okokTextUI" then
        return pcall(function() exports["okokTextUI"]:Open(text, opts.color or "darkblue", opts.position or "left") end)
    elseif mode == "cd_drawtextui" then
        TriggerEvent("cd_drawtextui:ShowUI", "show", text)
        return true
    elseif mode == "lation_ui" then
        return pcall(function() exports.lation_ui:showText(text) end)
    end
    if framezero.UI and framezero.UI.ShowText then
        framezero.UI.ShowText(text)
    end
    return true
end

function framezero.UIExtra.HideTextUI()
    local mode = activeTextUI()
    if mode == "ox_lib" then
        return pcall(function() exports.ox_lib:hideTextUI() end)
    elseif mode == "jg-textui" then
        return pcall(function() exports["jg-textui"]:HideText() end)
    elseif mode == "okokTextUI" then
        return pcall(function() exports["okokTextUI"]:Close() end)
    elseif mode == "cd_drawtextui" then
        TriggerEvent("cd_drawtextui:HideUI")
        return true
    elseif mode == "lation_ui" then
        return pcall(function() exports.lation_ui:hideText() end)
    end
    if framezero.UI and framezero.UI.HideText then
        framezero.UI.HideText()
    end
    return true
end

-- ContextMenu: { id, title, options = { { title, description?, icon?, disabled?, onSelect? } } }
function framezero.UIExtra.ContextMenu(data)
    if type(data) ~= "table" then return false end
    local forced = framezero.GetProviderOverride("client", "menu") or Config.Menu or "auto"

    if (forced == "auto" or forced == "ox_lib") and framezero.IsStarted("ox_lib") then
        local id = data.id or ("fz_menu_" .. tostring(math.random(10000, 99999)))
        exports.ox_lib:registerContext({
            id = id,
            title = data.title or "Menu",
            options = data.options or {},
            onExit = data.onExit, -- chamado ao fechar o menu / called when the menu is closed
        })
        exports.ox_lib:showContext(id)
        return true
    elseif (forced == "auto" or forced == "lation_ui") and framezero.IsStarted("lation_ui") then
        return pcall(function() exports.lation_ui:registerMenu(data); exports.lation_ui:showMenu(data.id) end)
    elseif (forced == "auto" or forced == "qb-menu") and framezero.IsStarted("qb-menu") then
        local items = { { header = data.title or "Menu", isMenuHeader = true } }
        for _, opt in ipairs(data.options or {}) do
            items[#items + 1] = {
                header = opt.title or opt.label or "",
                txt = opt.description or "",
                icon = opt.icon,
                disabled = opt.disabled == true,
                params = { isAction = true, event = function() if opt.onSelect then opt.onSelect() end end },
            }
        end
        exports["qb-menu"]:openMenu(items)
        return true
    elseif (forced == "auto" or forced == "envi-interact") and framezero.IsStarted("envi-interact") then
        local options = {}
        for i, opt in ipairs(data.options or {}) do
            options[#options + 1] = {
                key = tostring(i),
                label = opt.title or opt.label or "",
                selected = function() if opt.onSelect then opt.onSelect() end end,
            }
        end
        return pcall(function()
            exports["envi-interact"]:OpenChoiceMenu({
                title = data.title or "Menu",
                menuID = data.id or ("fz_envi_" .. tostring(math.random(10000, 99999))),
                position = data.position or "right",
                options = options,
            })
        end)
    end
    framezero.Log("warn", "ContextMenu: nenhum provider de menu disponível (ox_lib / qb-menu / lation_ui / envi-interact).")
    return false
end

-- InputDialog multi-campo / Multi-field InputDialog (ox_lib / lation_ui / qb-input)
function framezero.UIExtra.InputDialog(title, rows, opts)
    if framezero.IsStarted("ox_lib") then
        return exports.ox_lib:inputDialog(title or "Input", rows or {}, opts)
    elseif framezero.IsStarted("lation_ui") then
        local ok, res = pcall(function() return exports.lation_ui:input({ title = title or "Input", options = rows or {} }) end)
        return ok and res or nil
    elseif framezero.IsStarted("qb-input") then
        local inputs = {}
        for i, r in ipairs(rows or {}) do
            inputs[#inputs + 1] = {
                text = r.label or ("Campo " .. i),
                name = tostring(i),
                type = (r.type == "number" and "number") or (r.type == "select" and "select") or "text",
                isRequired = r.required == true,
                default = r.default,
                options = r.options,
            }
        end
        local res = exports["qb-input"]:ShowInput({ header = title or "Input", submitText = "OK", inputs = inputs })
        if not res then return nil end
        local out = {}
        for i = 1, #(rows or {}) do out[i] = res[tostring(i)] end
        return out
    end
    framezero.Log("warn", "InputDialog: nenhum provider de input disponível (ox_lib / lation_ui / qb-input).")
    return nil
end

-- AlertDialog: retorna "confirm" ou "cancel" / returns "confirm" or "cancel"
function framezero.UIExtra.AlertDialog(data)
    data = type(data) == "table" and data or {}
    if framezero.IsStarted("ox_lib") then
        return exports.ox_lib:alertDialog({
            header = data.header or data.title or "Aviso",
            content = data.content or data.message or "",
            centered = data.centered ~= false,
            cancel = data.cancel ~= false,
            labels = {
                confirm = data.confirmText or "Confirmar",
                cancel = data.cancelText or "Cancelar",
            },
        })
    elseif framezero.IsStarted("lation_ui") then
        local ok, res = pcall(function() return exports.lation_ui:alert(data) end)
        return ok and res or "cancel"
    end
    framezero.Log("warn", "AlertDialog: nenhum provider de alert disponível (ox_lib / lation_ui).")
    return "cancel"
end
