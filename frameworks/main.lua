Framework = { Client = {}, Server = {} }

for _, name in ipairs({ 'qbx_core', 'qb-core', 'es_extended' }) do
    if GetResourceState(name) == 'started' then
        Framework.Name = name
        break
    end
end

if not Framework.Name then
    print('^1[hype-dispatch] No supported framework found (qbx_core, qb-core, es_extended).^0')
end
