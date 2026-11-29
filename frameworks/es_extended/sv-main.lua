if Framework.Name ~= 'es_extended' then return end

local ESX = exports.es_extended:getSharedObject()

function Framework.Server.GetJob(src)
    local xPlayer = ESX.GetPlayerFromId(src)
    local job = xPlayer and xPlayer.job
    if not job then return end

    return { name = job.name, onDuty = job.onDuty ~= false }
end

function Framework.Server.GetCharacter(src)
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return end

    return { name = xPlayer.getName() }
end
