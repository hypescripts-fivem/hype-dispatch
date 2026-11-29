lib.locale()

Config = require 'config.config'

function Debug(message, ...)
    if Config.Debug then
        print(('[hype-dispatch] ' .. message):format(...))
    end
end

function DepartmentOf(job)
    if not job then return end
    return Config.Jobs[job.name] or ((job.type == 'leo' or job.type == 'ems') and job.type or nil)
end
