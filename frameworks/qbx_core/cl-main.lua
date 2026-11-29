if Framework.Name ~= 'qbx_core' then return end

function Framework.Client.GetJob()
    local job = exports.qbx_core:GetPlayerData().job
    if not job then return end

    return { name = job.name, type = job.type, onDuty = job.onduty == true }
end
