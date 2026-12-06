-- Textos en inglés, español y portugués. El idioma sale del cliente;
-- cualquier otro idioma usa el inglés.
local _, ns = ...

local locale = GetLocale()
-- Posición del nombre en las listas de Data.lua: 1 inglés, 2 español, 3 portugués.
ns.LANG = (locale == "esES" or locale == "esMX") and 2
    or (locale == "ptBR" or locale == "ptPT") and 3
    or 1

local TEXTS = {
    -- Inglés
    {
        TITLE = "Today's reals",
        SUMMARY = "Today: |cff00ff00%d|r collected · |cffffd100%d|r left\nYou have %d / %d",
        DUNGEON_LEFT = "(%d left)",
        NO_REALS = "(no reals)",
        MANUAL = "(marked by hand)",
        ONLY_PENDING = "Only what I'm missing",
        HINT = "Click a boss: mark or unmark it by hand",
        GOT = "+%d from %s. %d left in %s today.",
        NONE = "%s gave you no reals (you probably already got them today).",
        CAP = "|cffff4040Cap reached:|r %d of %d reals. Spend them at Pix Xizzix or you'll lose the next ones.",
        NEAR_CAP = "|cffff4040Careful:|r you have %d of %d reals. Spend them at Pix Xizzix before the cap.",
        ENTER_LEFT = "%d reals left in %s today. Type /reals to see which bosses.",
        ENTER_DONE = "No reals left in %s today.",
        CLEARED = "Today's list cleared.",
        HELP = "/reals opens or closes the window. /reals reset clears today's list.",
    },
    -- Español
    {
        TITLE = "Reales de hoy",
        SUMMARY = "Hoy: |cff00ff00%d|r cobrados · |cffffd100%d|r por sacar\nTienes %d / %d",
        DUNGEON_LEFT = "(%d por sacar)",
        NO_REALS = "(sin reales)",
        MANUAL = "(marcado a mano)",
        ONLY_PENDING = "Solo lo que me falta",
        HINT = "Clic en un jefe: marcar o desmarcar a mano",
        GOT = "+%d de %s. Te quedan %d por sacar hoy en %s.",
        NONE = "%s no te ha dado reales (seguramente ya lo cobraste hoy).",
        CAP = "|cffff4040Tope alcanzado:|r %d de %d reales. Gástalos con Pix Xizzix o perderás los siguientes.",
        NEAR_CAP = "|cffff4040Ojo:|r tienes %d de %d reales. Gástalos con Pix Xizzix antes del tope.",
        ENTER_LEFT = "Te quedan %d reales por sacar hoy en %s. Escribe /reales para ver qué jefes.",
        ENTER_DONE = "Ya no te quedan reales hoy en %s.",
        CLEARED = "Lista de hoy borrada.",
        HELP = "/reales abre o cierra la ventana. /reales reset borra la lista de hoy.",
    },
    -- Portugués
    {
        TITLE = "Reais de hoje",
        SUMMARY = "Hoje: |cff00ff00%d|r coletados · |cffffd100%d|r faltando\nVocê tem %d / %d",
        DUNGEON_LEFT = "(%d faltando)",
        NO_REALS = "(sem reais)",
        MANUAL = "(marcado à mão)",
        ONLY_PENDING = "Só o que falta",
        HINT = "Clique em um chefe: marcar ou desmarcar à mão",
        GOT = "+%d de %s. Faltam %d hoje em %s.",
        NONE = "%s não deu reais (provavelmente você já pegou hoje).",
        CAP = "|cffff4040Limite atingido:|r %d de %d reais. Gaste com Pix Xizzix ou perderá os próximos.",
        NEAR_CAP = "|cffff4040Atenção:|r você tem %d de %d reais. Gaste com Pix Xizzix antes do limite.",
        ENTER_LEFT = "Faltam %d reais hoje em %s. Digite /reais para ver quais chefes.",
        ENTER_DONE = "Não faltam reais hoje em %s.",
        CLEARED = "Lista de hoje apagada.",
        HELP = "/reais abre ou fecha a janela. /reais reset apaga a lista de hoje.",
    },
}

ns.L = TEXTS[ns.LANG]
