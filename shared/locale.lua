-- Shared translation helper. Other resources load it with '@rsg-core/shared/locale.lua'.
Locales = Locales or {}

function L(key, ...)
    local lang = GetConvar('rsg_locale', 'en')
    local text = (Locales[lang] and Locales[lang][key]) or (Locales.en and Locales.en[key]) or key
    if select('#', ...) > 0 then return text:format(...) end
    return text
end
