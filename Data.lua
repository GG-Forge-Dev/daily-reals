-- Jefes que sueltan Tarnished Undermine Reals (moneda 3469) en WoW Forever.
-- Fuente: Wowhead Forever, pestaña "Dropped by" de la moneda en inglés, español
-- y portugués (diciembre de 2026). Los nombres son los oficiales del juego.
-- Cada jefe: { id de PNJ, reales que da, { inglés, español, portugués } }.
-- instance: id de instancia (8.º valor de GetInstanceInfo). Las mazmorras nuevas
-- no lo traen: se aprende al matar su primer jefe.
local _, ns = ...

ns.CURRENCY_ID = 3469
ns.REAL_ITEM_ID = 226404
ns.CAP = 165

local DUNGEONS = {
    {
        key = "BRD", instance = 230,
        name = { "Blackrock Depths", "Profundidades de Roca Negra", "Abismo Rocha Negra" },
        bosses = {
            { 9016, 1, { "Bael'Gar", "Bael'Gar", "Bael'gar" } },
            { 9033, 1, { "General Angerforge", "General Forjira", "General Forjaversa" } },
            { 8983, 1, { "Golem Lord Argelmach", "Señor gólem Argelmach", "Lorde Golem Argelmach" } },
            { 9537, 1, { "Hurley Blackbreath", "Hurley Negrálito", "Hurley Bafonegro" } },
            { 9502, 1, { "Phalanx", "Falange", "Falange" } },
            { 9056, 1, { "Fineous Darkvire", "Finoso Virunegro", "Fineous Forçanegra" } },
            { 9017, 1, { "Lord Incendius", "Lord Incendius", "Lorde Incendius" } },
            { 9156, 1, { "Ambassador Flamelash", "Embajador Latifuego", "Embaixador Fogaçoite" } },
            { 9938, 1, { "Magmus", "Magmus", "Magmus" } },
            { 9019, 2, { "Emperor Dagran Thaurissan", "Emperador Dagran Thaurissan", "Imperador Dagran Thaurissan" } },
        },
    },
    {
        key = "LBRS", instance = 229,
        name = { "Lower Blackrock Spire", "Cumbre de Roca Negra Inferior", "Pico da Rocha Negra Inferior" },
        bosses = {
            { 9196, 1, { "Highlord Omokk", "Alto Señor Omokk", "Grão-lorde Omokk" } },
            { 9236, 1, { "Shadow Hunter Vosh'gajin", "Cazador de las Sombras Vosh'gajin", "Caçadora Sombria Vosh'gajin" } },
            { 9237, 1, { "War Master Voone", "Maestro de guerra Voone", "Senhor da Guerra Voone" } },
            { 10596, 1, { "Mother Smolderweb", "Madre Telabrasada", "Mãe Queimateia" } },
            { 10584, 1, { "Urok Doomhowl", "Urok Aullapocalipsis", "Urok Uivo-da-ruína" } },
            { 10220, 1, { "Halycon", "Halycon", "Halycon" } },
            { 10268, 1, { "Gizrul the Slavener", "Gizrul el esclavista", "Gizrul, o Subjugador" } },
            { 9568, 3, { "Overlord Wyrmthalak", "Señor supremo Vermiothalak", "Lorde Supremo Wyrmthalak" } },
        },
    },
    {
        key = "UBRS", instance = 229,
        name = { "Upper Blackrock Spire", "Cumbre de Roca Negra Superior", "Pico da Rocha Negra Superior" },
        bosses = {
            { 9816, 1, { "Pyroguard Emberseer", "Piroguardián brasadivino", "Piroguarda Mirabrasa" } },
            { 10429, 1, { "Warchief Rend Blackhand", "Jefe de Guerra Desgarro Puño Negro", "Chefe Guerreiro Laceral Mão Negra" } },
            { 10430, 1, { "The Beast", "La Bestia", "A Fera" } },
            { 10363, 3, { "General Drakkisath", "General Drakkisath", "General Drakkisath" } },
        },
    },
    {
        key = "SCHOLO", instance = 289,
        name = { "Scholomance", "Scholomance", "Scolomântia" },
        bosses = {
            { 10506, 1, { "Kirtonos the Herald", "Kirtonos el Heraldo", "Kirtonos, o Arauto" } },
            { 10503, 1, { "Jandice Barov", "Jandice Barov", "Janice Barov" } },
            { 11622, 1, { "Rattlegore", "Traquesangre", "Ossorrange" } },
            { 10433, 1, { "Marduk Blackpool", "Marduz Pozonegro", "Marduque Lagonero" } },
            { 10432, 1, { "Vectus", "Vectus", "Vectus" } },
            { 10508, 1, { "Ras Frostwhisper", "Ras Levescarcha", "Ras Friomúrmuro" } },
            { 10901, 1, { "Lorekeeper Polkelt", "Tradicionalista Polkelt", "Erudito Pulquério" } },
            { 10507, 1, { "The Ravenian", "El Devorador", "O Corvino" } },
            { 10505, 1, { "Instructor Malicia", "Instructor Malicia", "Instrutora Malícia" } },
            { 11261, 1, { "Doctor Theolen Krastinov", "Doctor Theolen Krastinov", "Doutor Theolen Krastinov" } },
            { 10502, 1, { "Lady Illucia Barov", "Lady Illucia Barov", "Lady Ilúcia Barov" } },
            { 10504, 1, { "Lord Alexei Barov", "Lord Alexei Barov", "Lorde Alexei Barov" } },
            { 1853, 1, { "Darkmaster Gandling", "Maestro oscuro Gandling", "Umbromestre Gandling" } },
        },
    },
    {
        key = "STRAT", instance = 329,
        name = { "Stratholme", "Stratholme", "Stratholme" },
        bosses = {
            { 11058, 1, { "Ezra Grimm", "Ezra Grimm", "Ezra Carranca" } },
            { 10808, 1, { "Timmy the Cruel", "Timmy el Cruel", "Tico, o Cruel" } },
            { 10516, 1, { "The Unforgiven", "El imperdonable", "O Imperdoável" } },
            { 11032, 1, { "Malor the Zealous", "Malor el Entusiasta", "Malor, o Zeloso" } },
            { 10997, 1, { "Cannon Master Willey", "Cañonero Jefe Willey", "Mestre de Canhões Gualter" } },
            { 10811, 1, { "Archivist Galford", "Archivista Galford", "Arquivista Galford" } },
            { 10812, 1, { "Grand Crusader Dathrohan", "Gran Cruzado Dathrohan", "Grão-Cruzado Dathrohan" } },
            { 11143, 1, { "Postmaster Malown", "Jefe de correos Gassol", "Chefe do Correio Malown" } },
            { 10436, 1, { "Baroness Anastari", "Baronesa Anastari", "Baronesa Anastari" } },
            { 10437, 1, { "Nerub'enkan", "Nerub'enkan", "Nerub'enkan" } },
            { 10438, 1, { "Maleki the Pallid", "Maleki el Pálido", "Malaki, o Pálido" } },
            { 10435, 1, { "Magistrate Barthilas", "Magistrado Barthilas", "Magistrado Barthilas" } },
            { 10439, 1, { "Ramstein the Gorger", "Ramstein el Empachador", "Ramstein, o Devorador" } },
            { 10440, 2, { "Baron Rivendare", "Barón Osahendido", "Barão Rivendare" } },
        },
    },
    {
        key = "DM", instance = 429,
        name = { "Dire Maul", "La Masacre", "Gládio Cruel" },
        bosses = {
            { 14354, 1, { "Pusillin", "Pusillín", "Pusillin" } },
            { 14327, 1, { "Lethtendris", "Lethtendris", "Letendris" } },
            { 13280, 1, { "Hydrospawn", "Hidromilecio", "Rebentágua" } },
            { 11490, 1, { "Zevrim Thornhoof", "Zevrim Pezuñahendida", "Zevrim Cascardo" } },
            { 11492, 1, { "Alzzin the Wildshaper", "Alzzin el Formaferal", "Azzin, o Selvamorfo" } },
            { 11489, 1, { "Tendris Warpwood", "Tendris Madeguerra", "Gavíneo Lenhatorta" } },
            { 11488, 1, { "Illyanna Ravenoak", "Illyanna Roblecuervo", "Illyanna Corvalho" } },
            { 11487, 1, { "Magister Kalendris", "Magister Kalendris", "Magíster Kalendris" } },
            { 11496, 1, { "Immol'thar", "Immol'thar", "Immol'thar" } },
            { 11486, 1, { "Prince Tortheldrin", "Príncipe Tortheldrin", "Príncipe Tortheldrin" } },
            { 11501, 3, { "King Gordok", "Rey Gordok", "Rei Gordok" } },
        },
    },
    {
        key = "ST", instance = 109,
        name = { "The Temple of Atal'Hakkar", "El Templo de Atal'Hakkar", "Templo de Atal'Hakkar" },
        bosses = {
            { 8580, 1, { "Atal'alarion", "Atal'alarion", "Atal'alarion" } },
            { 5721, 1, { "Dreamscythe", "Guadañasueños", "Darquimeros" } },
            { 5719, 1, { "Morphaz", "Morphaz", "Morphaz" } },
            { 5710, 1, { "Jammal'an the Prophet", "Jammal'an el Profeta", "Jammal'an, o Profeta" } },
            { 8440, 1, { "Shade of Hakkar", "Sombra de Hakkar", "Vulto de Hakkar" } },
            { 5709, 1, { "Shade of Eranikus", "Sombra de Eranikus", "Vulto de Erânicos" } },
        },
    },
    {
        key = "BLACKMAW",
        name = { "Blackmaw Hold", "Bastión Faucenegra", "Gruta Bocanera" },
        bosses = {
            { 247195, 1, { "Withermaw", "Faucemarchita", "Putrigórjeo" } },
            { 247198, 1, { "Bonesnout the Unbroken", "Morrohueso el Inquebrantable", "Focinhosso, o Inquebrável" } },
            { 247206, 1, { "Impaan the Imprisoner", "Diapaan el Diabólico", "Diabraan, o Diabrisionador" } },
            { 247231, 1, { "Unbound Spirit", "Espíritu desvinculado", "Espírito Desatado" } },
            { 247234, 1, { "Varrox Bleakhoof", "Varrox Pezuña Lúgubre", "Varrox Execrasco" } },
            { 247209, 1, { "Elder Shaman Bloodmane", "Chamán anciano Melenasangre", "Xamã Ancião Jubassangue" } },
            { 247207, 1, { "Blackmaw Behemoth", "Behemoth Faucenegra", "Beemote Bocanera" } },
        },
    },
    {
        key = "SHAPER",
        name = { "The Shaper's Terrace", "El Bancal del Creador", "O Terraço do Moldador" },
        bosses = {
            { 261809, 1, { "Nanaya", "Nanaya", "Nanaya" } },
            { 261812, 1, { "Thunderhoof", "Pezuña Trueno", "Casco do Trovão" } },
            { 261813, 1, { "Venomridge", "Crestaveneno", "Peçonhalta" } },
            { 262127, 1, { "Direhorn Matriarch", "Matriarca cuernoatroz", "Matriarca Escornante" } },
            { 261811, 1, { "Tor'Rel", "Tor'Rel", "Tor'Rel" } },
            { 253201, 1, { "Titanosaur", "Titanosaurio", "Titanossauro" } },
        },
    },
}

-- Se queda solo con el idioma del cliente. Cada jefe pasa a { id, nombre, reales }.
-- Índices: id de PNJ -> { dungeon = mazmorra, boss = jefe }, y nombre -> id de PNJ
-- (para reconocer un cadáver cuando el juego oculta su GUID).
ns.DUNGEONS = DUNGEONS
ns.BY_NPC = {}
ns.BY_NAME = {}
for _, d in ipairs(DUNGEONS) do
    d.name = d.name[ns.LANG]
    for i, b in ipairs(d.bosses) do
        local boss = { b[1], b[3][ns.LANG], b[2] }
        d.bosses[i] = boss
        ns.BY_NPC[boss[1]] = { dungeon = d, boss = boss }
        ns.BY_NAME[boss[2]] = boss[1]
    end
end

-- Id de encuentro (1.er valor de ENCOUNTER_END) -> id de PNJ. Dentro de las
-- mazmorras el juego oculta el nombre y el GUID de los PNJ, pero ENCOUNTER_END
-- llega en claro: así se sabe qué jefe ha caído sin tener que seleccionarlo.
-- Fuente: SetEncounterID de los módulos de DBM-Dungeons (diciembre de 2026); los
-- de Scholomance están comprobados en Forever. Los jefes sin encuentro (Ezra
-- Grimm, Pusillín, la Sombra de Hakkar) solo se reconocen al seleccionarlos.
ns.BY_ENCOUNTER = {
    -- Profundidades de Roca Negra
    [235] = 9016, [236] = 9033, [237] = 8983, [238] = 9537, [239] = 9502, [234] = 9056,
    [232] = 9017, [242] = 9156, [244] = 9938, [245] = 9019, [2790] = 9019,
    -- Cumbre de Roca Negra Inferior
    [267] = 9196, [268] = 9236, [269] = 9237, [270] = 10596, [271] = 10584, [274] = 10220,
    [273] = 10268, [275] = 9568,
    -- Cumbre de Roca Negra Superior
    [3062] = 9816, [3063] = 10429, [3068] = 10430, [3069] = 10363,
    -- Scholomance
    [2805] = 10506, [2804] = 10503, [2811] = 11622, [2809] = 10433, [2813] = 10432, [2810] = 10508,
    [2808] = 10901, [2812] = 10507, [2803] = 10505, [2802] = 11261, [2806] = 10502, [2807] = 10504,
    [2801] = 1853,
    -- Stratholme
    [474] = 10808, [472] = 10516, [476] = 11032, [475] = 10997, [477] = 10811, [478] = 10812,
    [1885] = 11143, [479] = 10436, [480] = 10437, [481] = 10438, [482] = 10435, [483] = 10439,
    [484] = 10440,
    -- La Masacre
    [345] = 14327, [344] = 13280, [343] = 11490, [346] = 11492, [350] = 11489, [347] = 11488,
    [348] = 11487, [349] = 11496, [361] = 11486, [368] = 11501,
    -- Templo Sumergido (Forever puede usar cualquiera de los dos ids)
    [3582] = 8580, [486] = 5721, [3588] = 5721, [490] = 5719, [3586] = 5719, [488] = 5710,
    [3589] = 5710, [493] = 5709, [3584] = 5709,
    -- Bastión Faucenegra
    [3315] = 247195, [3322] = 247198, [3316] = 247206, [3336] = 247231, [3334] = 247234,
    [3327] = 247209, [3323] = 247207,
    -- El Bancal del Creador
    [3502] = 261809, [3500] = 261812, [3501] = 261813, [3507] = 262127, [3498] = 253201,
}
