function Modules.Client.Notify.Send(text, kind)
    kind = kind or 'info'

    if GetResourceState('okokNotify') == 'started' then
        exports.okokNotify:Alert(locale('notify.title'), text, 5000, kind)
    elseif GetResourceState('ps-ui') == 'started' then
        exports['ps-ui']:Notify(text, kind, 5000)
    else
        lib.notify({ title = locale('notify.title'), description = text, type = kind == 'info' and 'inform' or kind, duration = 5000 })
    end
end

RegisterNetEvent('hype-dispatch:client:notify', Modules.Client.Notify.Send)
