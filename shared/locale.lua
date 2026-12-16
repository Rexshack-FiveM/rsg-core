-- Include with '@rsg-core/shared/locale.lua'. Each resource reads its own locales folder.
local function load(lang)
    local raw = LoadResourceFile(GetCurrentResourceName(), ('locales/%s.json'):format(lang))
    return raw and json.decode(raw) or nil
end
local fallback = load('en') or {}
local active = load(GetConvar('rsg_locale', 'en')) or fallback

function L(key, ...)
    local text = active[key] or fallback[key] or key
    if select('#', ...) > 0 then return text:format(...) end
    return text
end

function LocaleTable()
    local t = {}
    for k, v in pairs(fallback) do t[k] = active[k] or v end
    return t
end
