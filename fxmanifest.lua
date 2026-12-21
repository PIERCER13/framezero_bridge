--[[
    FRAMEZERO BRIDGE - MANIFESTO DA RESOURCE / RESOURCE MANIFEST

    [PT] Ordem de carga: shared, núcleo do servidor, frameworks, inventários, depois api.lua. Arquivos
         de núcleo carregam antes de api.lua.
    [EN] Load order: shared, server core, frameworks, inventories, then api.lua. Core files load before
         api.lua.
]]
fx_version "cerulean"
game "gta5"
lua54 "yes"

name "framezero_bridge"
author "PIERCER / FrameZero"
version "1.8.0"
description "FrameZero Bridge (ESX, QBCore, Qbox, vRP, vRPex, Creative)"

ui_page "web/index.html"

shared_scripts {
    "config/shared.lua",
    "locales/*.lua",
    "shared/init.lua",
    "shared/utils.lua", -- Utils (moeda, cache, locks) / Utils (currency, cache, locks)
    "shared/hooks.lua", -- Hooks & Cooldown
}

server_scripts {
    "server/core/*.lua",
    "server/frameworks/*.lua",
    "server/inventory/*.lua",
    "server/vehicles/*.lua",
    "server/phone/*.lua",
    "server/dispatch/*.lua",
    "server/doorlock/*.lua",
    "server/anticheat/*.lua",
    "server/api.lua",
    "server/slots.lua",
    "custom/server.lua",
}

client_scripts {
    "client/core/*.lua",
    "client/frameworks/*.lua",
    "client/phone/*.lua",
    "client/vehicles/*.lua",
    "client/dispatch/*.lua",
    "client/doorlock/*.lua",
    "client/minigames/*.lua",
    "client/streaming/*.lua",
    "client/anticheat/*.lua",
    "client/api.lua",
    "client/extra.lua",
    "custom/client.lua",
}

files {
    "import.lua",
    "web/index.html",
    "web/css/style.css",
    "web/js/app.js",
}

dependencies {
    "/onesync"
}

escrow_ignore {
    "*.lua",
    "config/*.lua",
    "client/**/*.lua",
    "custom/*.lua",
    "locales/*.lua",
    "server/**/*.lua",
    "shared/*.lua",
    "README.md",
    "README.pt-BR.md",
    "LICENSE.md",
}
