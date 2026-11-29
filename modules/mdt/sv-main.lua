-- MDT bridge: every alert also opens a dispatch call in the MDT you use.
-- To support another MDT, add an entry to Adapters keyed by its resource name.
--   create(data)        -> called once per department (or once per alert if perDepartment = false), returns a call id or nil
--   attach(src, callId) -> optional, puts the player on the call when they press the respond key
--
-- data = { department = 'leo' | 'ems', alertType, code, title, description, location, coords (vector3),
--          priority = 'high' | 'medium' | 'low', caller }

local PRIORITY_NUMBER = { low = 1, medium = 3, high = 5 }

local Adapters = {}

Adapters['hype-mdt'] = {
    perDepartment = true,

    create = function(resource, data)
        return exports[resource]:AddCall({
            department = data.department,
            code = data.code,
            title = data.title,
            description = data.description,
            location = data.location,
            coords = data.coords,
            priority = data.priority,
            caller = data.caller,
        })
    end,

    attach = function(resource, src, callId)
        callId = tonumber(callId)
        if callId then exports[resource]:AttachToCall(src, callId) end
    end,
}

-- https://docs.wasabiscripts.com/advanced-series/wasabi-mdt/exports
-- Wasabi dispatches have no department, so one call is created per alert.
-- `type` should match a dispatch type from wasabi_mdt's config; unknown alerts fall back to 'disturbance'.
local WASABI_TYPES = {
    shooting = 'shooting',
    driveby = 'shooting',
    melee = 'disturbance',
    theft = 'vehicle_theft',
    carjack = 'vehicle_theft',
    explosion = 'explosion',
    persondown = 'medical',
    officerdown = 'officer_down',
    call911 = 'disturbance',
    call911ems = 'medical',
}

Adapters['wasabi_mdt'] = {
    perDepartment = false,

    create = function(resource, data)
        local dispatch = exports[resource]:CreateDispatch({
            type = WASABI_TYPES[data.alertType] or 'disturbance',
            title = data.title,
            description = data.description,
            location = data.location,
            coords = data.coords,
            priority = PRIORITY_NUMBER[data.priority] or tonumber(data.priority) or 1,
            code = data.code,
            senderName = data.caller or locale('common.dispatch'),
        })

        return type(dispatch) == 'table' and (dispatch.id or dispatch.dispatch_number) or nil
    end,
}

-- https://docs.redutzu.com/redutzu-mdt/api-reference/exports/server#createdispatchcall
-- Required: type, code, priority, title. Calls have no department, so one call is created per alert.
-- `type` is sent as the hype alert name (shooting, carjack, ...); change REDUTZU_TYPES if your setup expects others.
local REDUTZU_TYPES = {}

Adapters['redutzu-mdt'] = {
    perDepartment = false,

    create = function(resource, data)
        local call = exports[resource]:CreateDispatchCall({
            type = REDUTZU_TYPES[data.alertType] or data.alertType or 'custom',
            code = data.code or '10-00',
            priority = data.priority or 'medium',
            title = data.title or locale('alerts.custom'),
            description = data.description,
            location = data.location,
            coords = data.coords,
        })

        return type(call) == 'table' and call.id or nil
    end,

    attach = function(resource, src, callId)
        callId = tonumber(callId)
        local officer = callId and exports[resource]:GetOfficer(src)
        if type(officer) ~= 'table' or not officer.callsign then return end

        exports[resource]:AttachUnitToDispatchCall(callId, officer.callsign, src)
    end,
}

-- https://docs.lbscripts.com/tablet/script-integration/server-exports/#adddispatch
-- Calls are sent to the jobs of each department from Config.Jobs (police / ems), so one call per department.
local LB_DISPATCH_TIME = 300 -- seconds a call stays in the tablet

local function jobsOf(department)
    local jobs = {}
    for job, kind in pairs(Config.Jobs) do
        if kind == department then jobs[#jobs + 1] = job end
    end
    return jobs
end

Adapters['lb-tablet'] = {
    perDepartment = true,

    create = function(resource, data)
        local jobs = jobsOf(data.department)
        if #jobs == 0 then return end

        local id = exports[resource]:AddDispatch({
            priority = data.priority or 'medium',
            code = data.code or '10-00',
            title = data.title or locale('alerts.custom'),
            description = data.description or '',
            location = {
                label = data.location or locale('common.unknown-location'),
                coords = vector2(data.coords.x, data.coords.y),
            },
            time = LB_DISPATCH_TIME,
            job = jobs,
        })

        if type(id) == 'table' then id = id[1] end
        return id or nil
    end,
}

local function activeMdt()
    local wanted = Config.MDT
    if not wanted then return end

    if wanted ~= 'auto' then
        if Adapters[wanted] and GetResourceState(wanted) == 'started' then return wanted, Adapters[wanted] end
        return
    end

    for _, name in ipairs({ 'hype-mdt', 'wasabi_mdt', 'redutzu-mdt', 'lb-tablet' }) do
        if GetResourceState(name) == 'started' then return name, Adapters[name] end
    end
end

-- Opens the MDT call(s) for an alert. Returns { [department] = callId }.
function Modules.Server.Mdt.CreateCalls(departments, data)
    local ids = {}
    local resource, adapter = activeMdt()
    if not adapter then return ids end

    local shared
    for index, department in ipairs(departments) do
        if adapter.perDepartment or index == 1 then
            data.department = department
            local ok, result = pcall(adapter.create, resource, data)
            if not ok then Debug('%s call failed: %s', resource, tostring(result)) end
            shared = ok and result or nil
        end

        ids[department] = shared
    end

    return ids
end

function Modules.Server.Mdt.Attach(src, callId)
    local resource, adapter = activeMdt()
    if not adapter or not adapter.attach then return end

    local ok, err = pcall(adapter.attach, resource, src, callId)
    if not ok then Debug('%s attach failed: %s', resource, tostring(err)) end
end

CreateThread(function()
    if Config.MDT and Config.MDT ~= 'auto' and not Adapters[Config.MDT] then
        print(('^3[hype-dispatch] Config.MDT = %q is not supported. Use \'auto\', false or one of: hype-mdt, wasabi_mdt, redutzu-mdt, lb-tablet^0'):format(Config.MDT))
    end
end)
