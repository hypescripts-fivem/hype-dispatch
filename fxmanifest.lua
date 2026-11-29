fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'vezironi'
description 'Hype Dispatch: automatic crime alerts (shootings, fights, vehicle theft, explosions, injured people) and 911 calls for police and EMS, sent to hype-mdt'
version '1.0.0'

dependencies {
    'ox_lib',
}

shared_scripts {
    '@ox_lib/init.lua',
    'shared/main.lua',
    'frameworks/main.lua',
    'modules/main.lua',
}

client_scripts {
    'frameworks/**/cl-main.lua',
    'modules/**/cl-main.lua',
    'client/cl-main.lua',
}

server_scripts {
    'frameworks/**/sv-main.lua',
    'modules/**/sv-main.lua',
    'server/sv-main.lua',
}

ui_page 'html/index.html'

files {
    'config/config.lua',
    'html/index.html',
    'html/style.css',
    'html/script.js',
}

escrow_ignore {
    'config/*.lua',
    'frameworks/**/*.lua',
    'modules/**/*.lua',
}
