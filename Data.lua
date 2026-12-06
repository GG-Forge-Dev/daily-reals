-- Jefes que sueltan Reales deslustrados de Minahonda (moneda 3469) en WoW Forever.
-- Fuente: Wowhead Forever, pestaña "Dropped by" de la moneda (diciembre de 2026).
-- Cada jefe: { id de PNJ, nombre en español, reales que da }.
-- instance es el id de instancia del mapa (no depende del idioma del cliente).
-- Las dos Cumbres de Roca Negra comparten la 229. Las mazmorras nuevas de Forever
-- no lo tienen: el addon lo aprende, con su nombre real, al matar el primer jefe.
local _, ns = ...

ns.CURRENCY_ID = 3469
ns.REAL_ITEM_ID = 226404
ns.CAP = 165

ns.DUNGEONS = {
    {
        name = "Profundidades de Roca Negra",
        instance = 230,
        bosses = {
            { 9016, "Bael'Gar", 1 },
            { 9033, "General Forjira", 1 },
            { 8983, "Señor gólem Argelmach", 1 },
            { 9537, "Hurley Negrálito", 1 },
            { 9502, "Falange", 1 },
            { 9056, "Finoso Virunegro", 1 },
            { 9017, "Lord Incendius", 1 },
            { 9156, "Embajador Latifuego", 1 },
            { 9938, "Magmus", 1 },
            { 9019, "Emperador Dagran Thaurissan", 2 },
        },
    },
    {
        name = "Cumbre de Roca Negra Inferior",
        instance = 229,
        bosses = {
            { 9196, "Alto Señor Omokk", 1 },
            { 9236, "Cazador de las Sombras Vosh'gajin", 1 },
            { 9237, "Maestro de guerra Voone", 1 },
            { 10596, "Madre Telabrasada", 1 },
            { 10584, "Urok Aullapocalipsis", 1 },
            { 10220, "Halycon", 1 },
            { 10268, "Gizrul el esclavista", 1 },
            { 9568, "Señor supremo Vermiothalak", 3 },
        },
    },
    {
        name = "Cumbre de Roca Negra Superior",
        instance = 229,
        bosses = {
            { 9816, "Piroguardián brasadivino", 1 },
            { 10429, "Jefe de Guerra Desgarro Puño Negro", 1 },
            { 10430, "La Bestia", 1 },
            { 10363, "General Drakkisath", 3 },
        },
    },
    {
        name = "Scholomance",
        instance = 289,
        bosses = {
            { 10506, "Kirtonos el Heraldo", 1 },
            { 10503, "Jandice Barov", 1 },
            { 11622, "Traquesangre", 1 },
            { 10433, "Marduz Pozonegro", 1 },
            { 10432, "Vectus", 1 },
            { 10508, "Ras Levescarcha", 1 },
            { 10901, "Tradicionalista Polkelt", 1 },
            { 10507, "El Devorador", 1 },
            { 10505, "Instructor Malicia", 1 },
            { 11261, "Doctor Theolen Krastinov", 1 },
            { 10502, "Lady Illucia Barov", 1 },
            { 10504, "Lord Alexei Barov", 1 },
            { 1853, "Maestro oscuro Gandling", 1 },
        },
    },
    {
        name = "Stratholme",
        instance = 329,
        bosses = {
            { 11058, "Ezra Grimm", 1 },
            { 10808, "Timmy el Cruel", 1 },
            { 10516, "El imperdonable", 1 },
            { 11032, "Malor el Entusiasta", 1 },
            { 10997, "Cañonero Jefe Willey", 1 },
            { 10811, "Archivista Galford", 1 },
            { 10812, "Gran Cruzado Dathrohan", 1 },
            { 11143, "Jefe de correos Gassol", 1 },
            { 10436, "Baronesa Anastari", 1 },
            { 10437, "Nerub'enkan", 1 },
            { 10438, "Maleki el Pálido", 1 },
            { 10435, "Magistrado Barthilas", 1 },
            { 10439, "Ramstein el Empachador", 1 },
            { 10440, "Barón Osahendido", 2 },
        },
    },
    {
        name = "La Masacre",
        instance = 429,
        bosses = {
            { 14354, "Pusillín", 1 },
            { 14327, "Lethtendris", 1 },
            { 13280, "Hidromilecio", 1 },
            { 11490, "Zevrim Pezuñahendida", 1 },
            { 11492, "Alzzin el Formaferal", 1 },
            { 11489, "Tendris Madeguerra", 1 },
            { 11488, "Illyanna Roblecuervo", 1 },
            { 11487, "Magister Kalendris", 1 },
            { 11496, "Immol'thar", 1 },
            { 11486, "Príncipe Tortheldrin", 1 },
            { 11501, "Rey Gordok", 3 },
        },
    },
    {
        name = "Templo de Atal'Hakkar",
        instance = 109,
        bosses = {
            { 8580, "Atal'alarion", 1 },
            { 5721, "Guadañasueños", 1 },
            { 5719, "Morphaz", 1 },
            { 5710, "Jammal'an el Profeta", 1 },
            { 8440, "Sombra de Hakkar", 1 },
            { 5709, "Sombra de Eranikus", 1 },
        },
    },
    {
        name = "Bastión Faucenegra",
        bosses = {
            { 247195, "Faucemarchita", 1 },
            { 247198, "Morrohueso el Inquebrantable", 1 },
            { 247206, "Diapaan el Diabólico", 1 },
            { 247231, "Espíritu desvinculado", 1 },
            { 247234, "Varrox Pezuña Lúgubre", 1 },
            { 247209, "Chamán anciano Melenasangre", 1 },
            { 247207, "Behemoth Faucenegra", 1 },
        },
    },
    {
        name = "Bancal del Modelador",
        bosses = {
            { 261809, "Nanaya", 1 },
            { 261812, "Pezuña Trueno", 1 },
            { 261813, "Crestaveneno", 1 },
            { 262127, "Matriarca cuernoatroz", 1 },
            { 261811, "Tor'Rel", 1 },
            { 253201, "Titanosaurio", 1 },
        },
    },
}

-- Índice: id de PNJ -> { mazmorra, jefe }
ns.BY_NPC = {}
for _, dungeon in ipairs(ns.DUNGEONS) do
    for _, boss in ipairs(dungeon.bosses) do
        ns.BY_NPC[boss[1]] = { dungeon = dungeon, boss = boss }
    end
end
