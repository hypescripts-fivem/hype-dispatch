local cooldowns = {}
local nextAlertId = 0

local function departmentOf(src)
    local job = Framework.Server.GetJob and Framework.Server.GetJob(src)
    return DepartmentOf(job), job and job.onDuty
end

local function characterOf(src)
    return Framework.Server.GetCharacter and Framework.Server.GetCharacter(src) or {}
end

local function recipients(channel)
    local list = {}

    for _, id in ipairs(GetPlayers()) do
        local src = tonumber(id)
        local kind, onDuty = departmentOf(src)
        if kind == channel and (onDuty or not Config.OnDutyOnly) then list[#list + 1] = src end
    end

    return list
end

-- Alert title: `title` from the config / SendAlert overrides it, otherwise locales (alerts.<type>)
local function titleOf(kind, settings)
    return settings.title or locale(('alerts.%s'):format(kind))
end

local function dispatch(alert, settings, preview)
    settings = settings or Config.Alerts[alert.type]
    if not settings then return end

    local title = titleOf(alert.type, settings)

    nextAlertId += 1

    local description = alert.description
    if not description then
        local parts = {}
        for _, line in ipairs(alert.lines or {}) do parts[#parts + 1] = line.text end
        description = #parts > 0 and table.concat(parts, ' · ') or nil
    end

    local channels = settings.recipients or { 'leo' }
    local callIds = Modules.Server.Mdt.CreateCalls(channels, {
        alertType = alert.type,
        code = settings.code,
        title = title,
        description = description,
        location = alert.street,
        coords = alert.coords,
        priority = settings.priority,
        caller = alert.caller,
    })

    for _, channel in ipairs(channels) do
        local payload = {
            id = nextAlertId,
            type = alert.type,
            callId = callIds[channel],
            channel = channel,
            code = settings.code,
            title = title,
            street = alert.street,
            lines = alert.lines or {},
            important = settings.important == true,
            coords = { x = alert.coords.x, y = alert.coords.y, z = alert.coords.z },
            blip = settings.blip,
        }

        local sent = false
        for _, src in ipairs(recipients(channel)) do
            TriggerClientEvent('hype-dispatch:client:alert', src, payload)
            if src == preview then sent = true end
        end

        if preview and not sent then TriggerClientEvent('hype-dispatch:client:alert', preview, payload) end
    end

    Debug('%s %s at %s', settings.code, title, tostring(alert.street))
    return nextAlertId
end

local function onCooldown(src, kind, seconds)
    local now = os.time()
    cooldowns[src] = cooldowns[src] or {}

    local last = cooldowns[src][kind]
    if last and now - last < (seconds or 30) then return true end

    cooldowns[src][kind] = now
    return false
end

local function trim(value, max)
    if type(value) ~= 'string' then return end
    value = value:gsub('^%s+', ''):gsub('%s+$', '')
    return value ~= '' and value:sub(1, max) or nil
end

local function cleanLines(lines)
    local list = {}
    if type(lines) ~= 'table' then return list end

    for _, line in ipairs(lines) do
        if type(line) == 'table' and #list < 5 then
            local text = trim(line.text, 80)
            if text then list[#list + 1] = { icon = trim(line.icon, 20) or 'info', text = text, plate = line.plate == true } end
        end
    end

    return list
end

local CLIENT_TYPES = { shooting = true, driveby = true, melee = true, theft = true, carjack = true, persondown = true, officerdown = true }

RegisterNetEvent('hype-dispatch:server:alert', function(kind, data)
    local src = source
    local settings = CLIENT_TYPES[kind] and Config.Alerts[kind]
    if not settings or not settings.enabled or type(data) ~= 'table' then return end

    local department, onDuty = departmentOf(src)
    if kind == 'officerdown' and not (department and onDuty) then return end
    if kind ~= 'officerdown' and kind ~= 'persondown' and Config.IgnoreOnDutyOffenders and department and onDuty then return end
    if onCooldown(src, kind, settings.cooldown) then return end

    local position = GetEntityCoords(GetPlayerPed(src))
    local coords = type(data.coords) == 'table' and vector3(tonumber(data.coords.x) or 0, tonumber(data.coords.y) or 0, tonumber(data.coords.z) or 0) or position
    if #(coords - position) > 80.0 then coords = position end

    dispatch({
        type = kind,
        coords = coords,
        street = trim(data.street, 80),
        lines = cleanLines(data.lines),
        caller = kind == 'officerdown' and characterOf(src).name or nil,
    })
end)

RegisterNetEvent('hype-dispatch:server:help', function(data)
    local src = source
    local settings = Config.Alerts.persondown
    if not settings or not settings.enabled or onCooldown(src, 'help', Config.Commands.cooldown) then return end

    local name = characterOf(src).name

    dispatch({
        type = 'persondown',
        coords = GetEntityCoords(GetPlayerPed(src)),
        street = trim(type(data) == 'table' and data.street, 80),
        lines = { { icon = 'user', text = locale('lines.needs-medical-help', name or locale('lines.someone')) } },
        caller = name,
    })
end)

local function emergencyCall(src, args, channel)
    local settings = Config.Alerts[channel == 'ems' and 'call911ems' or 'call911']
    if not settings or not settings.enabled then return end

    local message = trim(table.concat(args, ' '), 200)
    if not message then
        local command = channel == 'ems' and Config.Commands.ems or Config.Commands.police
        return Modules.Server.Notify.Send(src, locale('notify.call-usage', command), 'error')
    end

    if onCooldown(src, 'call', Config.Commands.cooldown) then
        return Modules.Server.Notify.Send(src, locale('notify.call-cooldown'), 'error')
    end

    TriggerClientEvent('hype-dispatch:client:street', src, channel, message)
end

RegisterNetEvent('hype-dispatch:server:call', function(channel, message, street)
    local src = source
    local kind = channel == 'ems' and 'call911ems' or 'call911'
    local settings = Config.Alerts[kind]
    message = trim(message, 200)
    if not settings or not message or onCooldown(src, 'callsend', Config.Commands.cooldown) then return end

    local character = characterOf(src)
    local name, phone = character.name, character.phone

    dispatch({
        type = kind,
        coords = GetEntityCoords(GetPlayerPed(src)),
        street = trim(street, 80),
        description = message,
        caller = phone and ('%s · %s'):format(name or locale('common.unknown'), phone) or name,
        lines = {
            { icon = 'phone', text = ('%s%s'):format(name or locale('lines.unknown-caller'), phone and (' · ' .. phone) or '') },
            { icon = 'message', text = message },
        },
    })

    Modules.Server.Notify.Send(src, channel == 'ems' and locale('notify.ems-notified') or locale('notify.police-notified'), 'success')
end)

if Config.Commands.police then
    RegisterCommand(Config.Commands.police, function(src, args) if src > 0 then emergencyCall(src, args, 'leo') end end, false)
end

if Config.Commands.ems then
    RegisterCommand(Config.Commands.ems, function(src, args) if src > 0 then emergencyCall(src, args, 'ems') end end, false)
end

local lastExplosions = {}

AddEventHandler('explosionEvent', function(sender, event)
    local settings = Config.Alerts.explosion
    if not settings or not settings.enabled or type(event) ~= 'table' then return end

    local src = tonumber(sender)
    if not src or src <= 0 then return end

    local department, onDuty = departmentOf(src)
    if Config.IgnoreOnDutyOffenders and department and onDuty then return end

    local coords = vector3(event.posX or 0.0, event.posY or 0.0, event.posZ or 0.0)
    local now = os.time()

    for key, explosion in pairs(lastExplosions) do
        if now - explosion.time > settings.cooldown then
            lastExplosions[key] = nil
        elseif #(explosion.coords - coords) < 100.0 then
            return
        end
    end

    lastExplosions[#lastExplosions + 1] = { coords = coords, time = now }
    if math.random() > (settings.chance or 1.0) then return end

    TriggerClientEvent('hype-dispatch:client:explosion', src, { x = coords.x, y = coords.y, z = coords.z })
end)

RegisterNetEvent('hype-dispatch:server:explosion', function(coords, street)
    local src = source
    if type(coords) ~= 'table' or onCooldown(src, 'explosion', 5) then return end

    dispatch({
        type = 'explosion',
        coords = vector3(tonumber(coords.x) or 0, tonumber(coords.y) or 0, tonumber(coords.z) or 0),
        street = trim(street, 80),
        lines = { { icon = 'fire', text = locale('lines.explosion') } },
    })
end)

RegisterNetEvent('hype-dispatch:server:respond', function(callId)
    local src = source
    if type(callId) ~= 'number' and type(callId) ~= 'string' then return end

    Modules.Server.Mdt.Attach(src, callId)
end)

AddEventHandler('playerDropped', function()
    cooldowns[source] = nil
end)

local TEST_ORDER = { 'shooting', 'driveby', 'melee', 'theft', 'carjack', 'explosion', 'persondown', 'officerdown', 'call911', 'call911ems' }

-- Sample lines for /dispatchtest, built per run so they follow the locale. Names, phones, plates and car models are sample data.
local function testLines()
    return {
        shooting = { { icon = 'user', text = locale('lines.male-suspect') }, { icon = 'gun', text = locale('weapons.handgun') } },
        driveby = { { icon = 'car', text = 'TEST123 Karin Sultan', plate = true }, { icon = 'palette', text = ('%s / %s'):format(locale('colors.black'), locale('colors.red')) }, { icon = 'gun', text = locale('weapons.submachine-gun') } },
        melee = { { icon = 'user', text = locale('lines.female-suspect') } },
        theft = { { icon = 'car', text = '46EEK572 Pegassi Zentorno', plate = true }, { icon = 'palette', text = locale('colors.white') }, { icon = 'user', text = locale('lines.male-suspect') } },
        carjack = { { icon = 'car', text = '81JKL204 Vapid Stanier', plate = true }, { icon = 'palette', text = locale('colors.blue') }, { icon = 'user', text = locale('lines.male-suspect') } },
        explosion = { { icon = 'fire', text = locale('lines.explosion') } },
        persondown = { { icon = 'user', text = locale('test.person-down') } },
        officerdown = {},
        call911 = { { icon = 'phone', text = 'John Doe · 555-0142' }, { icon = 'message', text = locale('test.call911-message') } },
        call911ems = { { icon = 'phone', text = 'Jane Roe · 555-0199' }, { icon = 'message', text = locale('test.call911ems-message') } },
    }
end

RegisterCommand('dispatchtest', function(src, args)
    if src <= 0 then return print('[hype-dispatch] /dispatchtest only works in game') end

    local only = args[1]
    if only and not Config.Alerts[only] then
        return Modules.Server.Notify.Send(src, locale('notify.test-unknown-alert', table.concat(TEST_ORDER, ', ')), 'error')
    end

    CreateThread(function()
        local street = lib.callback.await('hype-dispatch:client:streetName', src) or locale('test.location')

        local list = only and { only } or TEST_ORDER
        local samples = testLines()
        for i, kind in ipairs(list) do
            local settings = Config.Alerts[kind]
            if settings and settings.enabled then
                -- Spread the test blips in a circle around the player so they don't stack on one spot
                local coords = GetEntityCoords(GetPlayerPed(src))
                if #list > 1 then
                    local angle = (i - 1) * (2 * math.pi / #list)
                    coords = vector3(coords.x + math.cos(angle) * 60.0, coords.y + math.sin(angle) * 60.0, coords.z)
                end

                dispatch({
                    type = kind,
                    coords = coords,
                    street = street,
                    lines = samples[kind] or {},
                    description = locale('test.description', titleOf(kind, settings)),
                    caller = kind == 'officerdown' and locale('test.officer') or nil,
                }, nil, src)
                Wait(1500)
            end
        end

        Modules.Server.Notify.Send(src, locale('notify.test-finished'), 'success')
    end)
end, true)

exports('SendAlert', function(data)
    if type(data) ~= 'table' or not data.coords then return end

    return dispatch({
        type = 'custom',
        coords = vector3(data.coords.x + 0.0, data.coords.y + 0.0, (data.coords.z or 0) + 0.0),
        street = data.street,
        lines = cleanLines(data.lines),
        description = data.description,
        caller = data.caller,
    }, {
        code = data.code or '10-00',
        title = data.title or locale('alerts.custom'),
        recipients = data.recipients or { 'leo' },
        priority = data.priority or 'medium',
        important = data.important,
        blip = data.blip or { sprite = 161, color = 84, scale = 1.0 },
    })
end)
