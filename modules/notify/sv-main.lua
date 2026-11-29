function Modules.Server.Notify.Send(src, text, kind)
    TriggerClientEvent('hype-dispatch:client:notify', src, text, kind)
end
