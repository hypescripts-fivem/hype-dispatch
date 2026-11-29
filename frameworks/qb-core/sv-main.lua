if Framework.Name ~= 'qb-core' then return end

local QBCore = exports['qb-core']:GetCoreObject()

local function playerData(src)
    local player = QBCore.Functions.GetPlayer(src)
    return player and player.PlayerData
end

function Framework.Server.GetJob(src)
    local data = playerData(src)
    local job = data and data.job
    if not job then return end

    return { name = job.name, type = job.type, onDuty = job.onduty == true }
end

function Framework.Server.GetCharacter(src)
    local data = playerData(src)
    local info = data and data.charinfo
    if not info then return end

    return { name = ('%s %s'):format(info.firstname or '', info.lastname or ''), phone = info.phone }
end
