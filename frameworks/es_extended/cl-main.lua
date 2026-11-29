if Framework.Name ~= 'es_extended' then return end

local ESX = exports.es_extended:getSharedObject()

function Framework.Client.GetJob()
    local job = ESX.GetPlayerData().job
    if not job then return end

    return { name = job.name, onDuty = job.onDuty ~= false }
end
