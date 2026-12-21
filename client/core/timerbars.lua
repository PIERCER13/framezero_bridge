--[[
    FRAMEZERO BRIDGE - BARRAS DE TEMPO / TIMER BARS

    [PT] Barras no canto inferior direito da tela, empilhadas, com rótulo, texto e barra de progresso
         opcional. Desenhadas só enquanto existir alguma barra, então não custam nada quando vazio. As
         barras de um resource somem sozinhas quando ele para.
    [EN] Stacked bars in the bottom-right corner of the screen, with label, text and an optional progress
         bar. Drawn only while a bar exists, so they cost nothing when empty. A resource's bars disappear
         by themselves when it stops.
]]

framezero = framezero or {}
framezero.TimerBars = framezero.TimerBars or {}

local bars = {}    -- id -> { label, text, progress, color, res }
local order = {}   -- ordem de criação / creation order
local drawing = false

local function removeFromOrder(id)
    for i = #order, 1, -1 do
        if order[i] == id then table.remove(order, i) end
    end
end

local function drawText(text, x, y, scale, r, g, b, alignRight)
    SetTextFont(4)
    SetTextScale(0.0, scale)
    SetTextColour(r, g, b, 255)
    SetTextOutline()
    if alignRight then
        SetTextRightJustify(true)
        SetTextWrap(0.0, x)
    end
    BeginTextCommandDisplayText("STRING")
    AddTextComponentSubstringPlayerName(tostring(text))
    EndTextCommandDisplayText(alignRight and 0.0 or x, y)
end

local function startDrawing()
    if drawing then return end
    drawing = true
    CreateThread(function()
        while next(bars) do
            local baseY = 0.955
            for i = #order, 1, -1 do
                local bar = bars[order[i]]
                if bar then
                    local y = baseY - ((#order - i) * 0.034)
                    DrawRect(0.9, y, 0.18, 0.028, 0, 0, 0, 150)
                    if bar.progress then
                        local p = math.max(0.0, math.min(1.0, bar.progress))
                        DrawRect(0.9 - (0.18 * (1.0 - p)) / 2, y + 0.0105, 0.18 * p, 0.005, bar.color[1], bar.color[2], bar.color[3], 220)
                    end
                    drawText(bar.label, 0.815, y - 0.012, 0.3, 255, 255, 255, false)
                    drawText(bar.text, 0.988, y - 0.013, 0.34, bar.color[1], bar.color[2], bar.color[3], true)
                end
            end
            Wait(0)
        end
        drawing = false
    end)
end

--- Cria ou atualiza uma barra / Creates or updates a bar.
--- opts = { label = "Tempo", text = "01:30", progress = 0.0-1.0?, color = {r, g, b}? }
function framezero.TimerBars.Set(id, opts)
    if type(id) ~= "string" or type(opts) ~= "table" then return false end
    local bar = bars[id]
    if not bar then
        bar = { color = { 255, 255, 255 }, res = GetInvokingResource() or framezero.Resource }
        bars[id] = bar
        order[#order + 1] = id
    end
    if opts.label ~= nil then bar.label = tostring(opts.label) end
    if opts.text ~= nil then bar.text = tostring(opts.text) end
    bar.progress = tonumber(opts.progress) or (opts.progress == nil and bar.progress or nil)
    if type(opts.color) == "table" then
        bar.color = { opts.color[1] or 255, opts.color[2] or 255, opts.color[3] or 255 }
    end
    startDrawing()
    return true
end

function framezero.TimerBars.Remove(id)
    if not bars[id] then return false end
    bars[id] = nil
    removeFromOrder(id)
    return true
end

function framezero.TimerBars.Clear()
    bars, order = {}, {}
    return true
end

-- Remove as barras de um resource que parou / Removes the bars of a stopped resource
AddEventHandler("onResourceStop", function(res)
    for id, bar in pairs(bars) do
        if bar.res == res then
            bars[id] = nil
            removeFromOrder(id)
        end
    end
end)
