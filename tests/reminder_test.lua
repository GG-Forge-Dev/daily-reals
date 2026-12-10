-- El recordatorio de reales sin recoger. Dentro de las mazmorras el juego
-- oculta el nombre y el GUID de los PNJ, así que el aviso tiene que salir con
-- ENCOUNTER_END aunque no selecciones el cadáver.
local T = {}

-- Fuera de la mazmorra se olvida lo pendiente; luego se entra en Scholomance.
local function EnterScholomance(WOW)
    WOW.instance = nil
    WOW.fire("ZONE_CHANGED_NEW_AREA")
    WOW.instance = { name = "Scholomance", type = "party", id = 289 }
    WOW.fire("ZONE_CHANGED_NEW_AREA")
end

-- Texto visible del recordatorio que nombra al jefe, o nil.
local function Reminder(WOW, bossName)
    return WOW.find(UIParent, function(o)
        return type(o.text) == "string" and o.text:find(bossName, 1, true) ~= nil
            and o.parent and o.parent:IsShown()
    end)
end

T["al derrotar a un jefe de la lista avisa aunque no lo selecciones"] = function(ns, WOW)
    EnterScholomance(WOW)
    local name = ns.BY_NPC[11622].boss[2] -- Rattlegore
    -- Así llega en Forever: el id del encuentro (2811) y su nombre, y 1 = derrotado.
    WOW.fire("ENCOUNTER_END", 2811, name, 1, 5, 1)
    assert(Reminder(WOW, name), "debería avisar de que " .. name .. " tiene reales sin recoger")
end

T["usa el id del encuentro aunque su nombre no sea el del PNJ"] = function(ns, WOW)
    EnterScholomance(WOW)
    local name = ns.BY_NPC[10508].boss[2] -- Ras Frostwhisper; el encuentro se llama distinto
    WOW.fire("ENCOUNTER_END", 2810, "Ras Murmuhielo", 1, 5, 1)
    assert(Reminder(WOW, name), "debería avisar de " .. name)
end

T["si el encuentro no está en la lista lo reconoce por el nombre"] = function(ns, WOW)
    EnterScholomance(WOW)
    local name = ns.BY_NPC[261811].boss[2] -- Tor'Rel, sin id de encuentro conocido
    WOW.fire("ENCOUNTER_END", 999999, name, 1, 5, 1)
    assert(Reminder(WOW, name), "debería avisar de " .. name)
end

T["un intento fallido no avisa"] = function(ns, WOW)
    EnterScholomance(WOW)
    local name = ns.BY_NPC[1853].boss[2] -- Gandling
    WOW.fire("ENCOUNTER_END", 2801, name, 1, 5, 0)
    assert(not Reminder(WOW, name), "no debería avisar si el grupo no ha derrotado al jefe")
end

T["cada encuentro de Data.lua apunta a un jefe de la lista"] = function(ns)
    for encounterID, npcId in pairs(ns.BY_ENCOUNTER) do
        assert(ns.BY_NPC[npcId], "el encuentro " .. encounterID .. " apunta a un PNJ que no está: " .. npcId)
    end
end

return T
