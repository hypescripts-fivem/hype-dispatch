if Framework.Name ~= 'qb-core' then return end

local QBCore = exports['qb-core']:GetCoreObject()

function Framework.Client.GetJob()
    local job = QBCore.Functions.GetPlayerData().job
    if not job then return end

    return { name = job.name, type = job.type, onDuty = job.onduty == true }
end
