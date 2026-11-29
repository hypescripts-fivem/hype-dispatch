local blacklist = {}
for _, name in ipairs(Config.WeaponBlacklist) do blacklist[joaat(name)] = true end

local lastAlert
local lastVehicle

local function myDepartment()
    local job = Framework.Client.GetJob and Framework.Client.GetJob()
    return DepartmentOf(job), job and job.onDuty
end

local function exempt()
    if not Config.IgnoreOnDutyOffenders then return false end
    local kind, onDuty = myDepartment()
    return kind ~= nil and onDuty
end

local function streetOf(coords)
    local street, crossing = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local name = GetStreetNameFromHashKey(street)
    local cross = crossing ~= 0 and GetStreetNameFromHashKey(crossing) or nil
    local zone = GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z))
    local text = cross and cross ~= '' and ('%s / %s'):format(name, cross) or name
    if zone and zone ~= 'NULL' and zone ~= '' then text = ('%s, %s'):format(text, zone) end
    return text
end

local function genderLine(ped)
    return { icon = 'user', text = IsPedMale(ped) and locale('lines.male-suspect') or locale('lines.female-suspect') }
end

local WEAPON_GROUPS = {
    [416676503] = 'handgun', [-957766203] = 'submachine-gun', [970310034] = 'assault-rifle', [860033945] = 'shotgun',
    [-1212426201] = 'sniper-rifle', [1159398588] = 'machine-gun', [-1569042529] = 'heavy-weapon',
}

local function weaponLine(ped)
    local group = WEAPON_GROUPS[GetWeapontypeGroup(GetSelectedPedWeapon(ped))]
    return group and { icon = 'gun', text = locale('weapons.' .. group) } or nil
end

-- Config.Colors holds English colour names; they double as ids for locales (colors.<name>) and the NUI swatches
local function colorName(name)
    if not name then return end
    local key = 'colors.' .. name:lower()
    local text = locale(key)
    return text ~= key and text or name
end

local function vehicleLines(vehicle)
    local model = GetEntityModel(vehicle)
    local label = GetLabelText(GetDisplayNameFromVehicleModel(model))
    if label == 'NULL' then label = GetDisplayNameFromVehicleModel(model) end

    local primary, secondary = GetVehicleColours(vehicle)
    local color = colorName(Config.Colors[primary]) or locale('colors.unknown')
    local second = colorName(Config.Colors[secondary])
    if second and second ~= color then color = ('%s / %s'):format(color, second) end

    local plate = (GetVehicleNumberPlateText(vehicle):gsub('^%s+', ''):gsub('%s+$', ''))
    return {
        { icon = 'car', text = ('%s %s'):format(plate, label), plate = true },
        { icon = 'palette', text = color },
    }
end

local function witnessed(kind)
    local settings = Config.Alerts[kind]
    if not settings or not settings.enabled then return false end
    if (settings.chance or 1.0) >= 1.0 then return true end

    local ped = cache.ped
    local coords = GetEntityCoords(ped)
    local count = 0

    for _, other in ipairs(GetGamePool('CPed')) do
        if other ~= ped and not IsPedAPlayer(other) and IsPedHuman(other) and not IsPedDeadOrDying(other, true)
            and #(GetEntityCoords(other) - coords) <= Config.Witness.radius then
            count += 1
            if count >= 12 then break end
        end
    end

    if count == 0 then
        Debug('%s: no witnesses', kind)
        return false
    end

    local chance = settings.chance * math.min(2.0, count / 6)
    local hour = GetClockHours()
    if hour >= 21 or hour < 5 then chance *= Config.Witness.nightFactor end

    local roll = math.random()
    Debug('%s: %d witnesses, chance %.2f, roll %.2f', kind, count, chance, roll)
    return roll <= chance
end

local cooldowns = {}

local function ready(kind)
    local now = GetGameTimer()
    if cooldowns[kind] and now - cooldowns[kind] < (Config.Alerts[kind].cooldown or 30) * 1000 then return false end
    cooldowns[kind] = now
    return true
end

local function report(kind, lines, coords)
    coords = coords or GetEntityCoords(cache.ped)
    TriggerServerEvent('hype-dispatch:server:alert', kind, { coords = { x = coords.x, y = coords.y, z = coords.z }, street = streetOf(coords), lines = lines })
    Debug('reported %s', kind)
end

CreateThread(function()
    while true do
        local ped = cache.ped
        local sleep = 250

        if IsPedArmed(ped, 4) then
            sleep = 0
            if IsPedShooting(ped) and not exempt() then
                local weapon = GetSelectedPedWeapon(ped)
                if not blacklist[weapon] and not IsPedCurrentWeaponSilenced(ped) then
                    local vehicle = cache.vehicle
                    local kind = vehicle and Config.DrivebyClasses[GetVehicleClass(vehicle)] and 'driveby' or 'shooting'
                    if Config.Alerts[kind].enabled and ready(kind) and witnessed(kind) then
                        local lines = { genderLine(ped), weaponLine(ped) }
                        if kind == 'driveby' then
                            lines = vehicleLines(vehicle)
                            lines[#lines + 1] = weaponLine(ped)
                        end
                        report(kind, lines)
                    end
                end
            end
        elseif IsPedInMeleeCombat(ped) and not exempt() then
            local target = GetMeleeTargetForPed(ped)
            if target ~= 0 and HasEntityBeenDamagedByEntity(target, ped, true) and Config.Alerts.melee.enabled and ready('melee') and witnessed('melee') then
                report('melee', { genderLine(ped) })
            end
        end

        local vehicle = GetVehiclePedIsTryingToEnter(ped)
        if vehicle ~= 0 and vehicle ~= lastVehicle and GetSeatPedIsTryingToEnter(ped) == -1 and not exempt() then
            local driver = GetPedInVehicleSeat(vehicle, -1)
            local kind

            if driver ~= 0 and not IsPedAPlayer(driver) then
                kind = 'carjack'
            elseif GetVehicleDoorLockStatus(vehicle) == 2 or IsVehicleAlarmActivated(vehicle) then
                kind = 'theft'
            end

            if kind then
                lastVehicle = vehicle
                if Config.Alerts[kind].enabled and ready(kind) and witnessed(kind) then
                    local lines = vehicleLines(vehicle)
                    lines[#lines + 1] = genderLine(ped)
                    report(kind, lines, GetEntityCoords(vehicle))
                end
            end
        end

        Wait(sleep)
    end
end)

local function isDown()
    local state = LocalPlayer.state
    if state.isDead ~= nil then return state.isDead == true end
    return IsEntityDead(cache.ped)
end

CreateThread(function()
    local wasDown = false

    while true do
        local down = isDown()

        if down and not wasDown then
            local kind, onDuty = myDepartment()
            local coords = GetEntityCoords(cache.ped)

            if kind == 'leo' and onDuty then
                if Config.Alerts.officerdown.enabled and ready('officerdown') then report('officerdown', {}, coords) end
            elseif Config.Alerts.persondown.enabled and ready('persondown') and witnessed('persondown') then
                report('persondown', { genderLine(cache.ped) }, coords)
            end
        end

        wasDown = down
        Wait(1000)
    end
end)

RegisterCommand('hype_dispatch_help', function()
    if not isDown() then return end
    TriggerServerEvent('hype-dispatch:server:help', { street = streetOf(GetEntityCoords(cache.ped)) })
    Modules.Client.Notify.Send(locale('notify.called-medical-help'), 'info')
end, false)

if Config.Commands.downKey then
    RegisterKeyMapping('hype_dispatch_help', locale('keybinds.call-ems'), 'keyboard', Config.Commands.downKey)
end

RegisterNetEvent('hype-dispatch:client:explosion', function(coords)
    TriggerServerEvent('hype-dispatch:server:explosion', coords, streetOf(vector3(coords.x, coords.y, coords.z)))
end)

RegisterNetEvent('hype-dispatch:client:street', function(channel, message)
    TriggerServerEvent('hype-dispatch:server:call', channel, message, streetOf(GetEntityCoords(cache.ped)))
end)

lib.callback.register('hype-dispatch:client:streetName', function()
    return streetOf(GetEntityCoords(cache.ped))
end)

local localesSent = false

-- ox_lib language changed in game: send the new dictionary with the next NUI message
AddEventHandler('ox_lib:setLocale', function() localesSent = false end)

-- The NUI gets the locales once, right before the first message it receives.
-- lib.getLocales() is the same dictionary locale() uses: en.json with the active language on top, flattened to 'a.b' keys.
local function sendNui(message)
    if not localesSent then
        localesSent = true
        SendNUIMessage({ action = 'locales', locales = lib.getLocales() })
    end
    SendNUIMessage(message)
end

local function addBlip(alert)
    local settings = alert.blip or {}
    local blip = AddBlipForCoord(alert.coords.x, alert.coords.y, alert.coords.z)

    -- linden_outlawalert look (smaller scale): default sprite 161, colour 84, scale 1.0, category 2, short range
    SetBlipSprite(blip, settings.sprite or 161)
    SetBlipHighDetail(blip, true)
    SetBlipScale(blip, settings.scale or 1.0)
    SetBlipColour(blip, settings.color or 84)
    SetBlipAlpha(blip, 255)
    SetBlipAsShortRange(blip, true)
    SetBlipCategory(blip, 2)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(('%s - %s'):format(alert.code, alert.title))
    EndTextCommandSetBlipName(blip)

    CreateThread(function()
        Wait((Config.Blip.time or 60) * 1000)

        -- linden style fade: alpha drops by 1 per step until 0, then the blip is removed
        local stepWait = math.max(1, math.floor((Config.Blip.fade or 15) * 1000 / 255))
        for alpha = 254, 0, -1 do
            if not DoesBlipExist(blip) then return end
            Wait(stepWait)
            SetBlipAlpha(blip, alpha)
        end

        RemoveBlip(blip)
    end)
end

RegisterNetEvent('hype-dispatch:client:alert', function(alert)
    if type(alert) ~= 'table' then return end

    lastAlert = alert
    alert.distance = math.floor(#(GetEntityCoords(cache.ped) - vector3(alert.coords.x, alert.coords.y, alert.coords.z)))

    local duration = (Config.Display.duration or 8000) * (alert.important and 2 or 1)
    sendNui({ action = 'alert', data = alert, duration = duration, max = Config.Display.max, key = Config.RespondKey })
    addBlip(alert)

    if Config.Display.sound then
        if alert.important then
            PlaySoundFrontend(-1, 'TIMER_STOP', 'HUD_MINI_GAME_SOUNDSET', true)
        end
        PlaySoundFrontend(-1, 'Event_Message_Purple', 'GTAO_FM_Events_Soundset', true)
    end
end)

RegisterCommand('hype_dispatch_respond', function()
    if not lastAlert then return end

    SetNewWaypoint(lastAlert.coords.x + 0.0, lastAlert.coords.y + 0.0)
    if lastAlert.callId then TriggerServerEvent('hype-dispatch:server:respond', lastAlert.callId) end
    sendNui({ action = 'responding', id = lastAlert.id })
    Modules.Client.Notify.Send(locale('notify.responding', lastAlert.code, lastAlert.title), 'success')
end, false)

if Config.RespondKey then
    RegisterKeyMapping('hype_dispatch_respond', locale('keybinds.respond'), 'keyboard', Config.RespondKey)
end
