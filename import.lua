--[[
    FRAMEZERO BRIDGE - IMPORTAÇÃO PARA OUTROS SCRIPTS / IMPORT FOR OTHER SCRIPTS

    [PT] Carregue com @framezero_bridge/import.lua para usar o objeto framezero em qualquer script.
    [EN] Load with @framezero_bridge/import.lua to use the framezero object in any script.
]]
local BRIDGE = "framezero_bridge"
local api

local function load()
    if api then return api end
    if GetResourceState(BRIDGE) ~= "started" then
        error(("^1[%s] a resource %s não está iniciada. Coloque 'ensure %s' antes deste script no server.cfg.^0")
            :format(GetCurrentResourceName(), BRIDGE, BRIDGE), 3)
    end
    api = exports[BRIDGE]:GetFramezero()
    return api
end

local dbProxy
local function wrapDb()
    if dbProxy then return dbProxy end
    dbProxy = setmetatable({
        -- Roda o callback localmente na thread do próprio resource para evitar yield cross-resource
        -- Runs the callback locally in the resource's own thread to avoid a cross-resource yield
        Ready = function(cb)
            if type(cb) ~= "function" then return false end
            CreateThread(function()
                framezero.WaitReady()
                local rawDb = load().DB
                if rawDb and rawDb.WaitReady then rawDb.WaitReady() end
                cb()
            end)
            return true
        end,
    }, {
        __index = function(_, key)
            local rawDb = load().DB
            return rawDb and rawDb[key]
        end,
    })
    return dbProxy
end

-- Carrega a API na primeira vez que alguma função é usada
-- Loads the API the first time any function is used
framezero = setmetatable({}, {
    __index = function(_, key)
        if key == "DB" and IsDuplicityVersion() then
            return wrapDb()
        end
        local value = load()[key]
        -- Uma função vinda por export chega como tabela chamável: sem isto,
        -- type(framezero.X) == "function" dá falso nos scripts que usam a bridge
        -- A function that comes through an export arrives as a callable table: without this,
        -- type(framezero.X) == "function" is false in the scripts that use the bridge
        if type(value) == "table" and rawget(value, "__cfx_functionReference") then
            return function(...) return value(...) end
        end
        return value
    end,
})

-- Espera a bridge terminar de detectar o framework (use dentro de uma thread)
-- Waits for the bridge to finish detecting the framework (use inside a thread)
function framezero.WaitReady(timeoutMs)
    local deadline = GetGameTimer() + (timeoutMs or 15000)
    while GetGameTimer() < deadline do
        if GetResourceState(BRIDGE) == "started" and exports[BRIDGE]:IsReady() then return true end
        Wait(100)
    end
    return false
end
