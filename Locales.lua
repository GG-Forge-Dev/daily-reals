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
        SLASH = "/reals",
        SUMMARY = "|cff00ff00%d|r collected · |cffffd100%d|r left · %d/%d",
        FILTER = "Missing only",
        DUNGEON_LEFT = "(%d left)",
        NO_REALS = "(no reals)",
        MANUAL = "(marked by hand)",
        GOT = "+%d from %s. %d left in %s today.",
        NONE = "%s gave you no reals (you probably already got them today).",
        CAP = "|cffff4040Cap reached:|r %d of %d reals. Spend them at Pix Xizzix or you'll lose the next ones.",
        NEAR_CAP = "|cffff4040Careful:|r you have %d of %d reals. Spend them at Pix Xizzix before the cap.",
        ENTER_LEFT = "%d reals left in %s today. Type /reals to see which bosses.",
        ENTER_DONE = "No reals left in %s today.",
        CLEARED = "Today's list cleared.",
        HELP = "/reals: open or close the window. /reals reset: clear today's list. /reals minimap: show or hide the minimap icon. /reals reminder: turn the loot reminder on or off.",
        TIP = "Click: open or close the window.\nIn the window, click a boss to mark it by hand or a dungeon to fold it.",
        MINIMAP_ON = "Minimap icon shown.",
        MINIMAP_OFF = "Minimap icon hidden. /reals minimap brings it back.",
        REMIND = "Loot %s |cff00ff00+%d|r",
        REMIND_MORE = " (+%d more)",
        TOOLTIP = "%d reals to collect",
        REMINDER_ON = "Loot reminder on.",
        REMINDER_OFF = "Loot reminder off. /reals reminder turns it back on.",
    },
    -- Español
    {
        SLASH = "/reales",
        SUMMARY = "|cff00ff00%d|r cobrados · |cffffd100%d|r por sacar · %d/%d",
        FILTER = "Solo faltan",
        DUNGEON_LEFT = "(%d por sacar)",
        NO_REALS = "(sin reales)",
        MANUAL = "(marcado a mano)",
        GOT = "+%d de %s. Te quedan %d por sacar hoy en %s.",
        NONE = "%s no te ha dado reales (seguramente ya lo cobraste hoy).",
        CAP = "|cffff4040Tope alcanzado:|r %d de %d reales. Gástalos con Pix Xizzix o perderás los siguientes.",
        NEAR_CAP = "|cffff4040Ojo:|r tienes %d de %d reales. Gástalos con Pix Xizzix antes del tope.",
        ENTER_LEFT = "Te quedan %d reales por sacar hoy en %s. Escribe /reales para ver qué jefes.",
        ENTER_DONE = "Ya no te quedan reales hoy en %s.",
        CLEARED = "Lista de hoy borrada.",
        HELP = "/reales: abre o cierra la ventana. /reales reset: borra la lista de hoy. /reales minimap: muestra u oculta el icono del minimapa. /reales recordatorio: activa o desactiva el recordatorio de saqueo.",
        TIP = "Clic: abre o cierra la ventana.\nEn la ventana, clic en un jefe para marcarlo a mano o en una mazmorra para plegarla.",
        MINIMAP_ON = "Icono del minimapa visible.",
        MINIMAP_OFF = "Icono del minimapa oculto. /reales minimap lo vuelve a mostrar.",
        REMIND = "Saquea a %s |cff00ff00+%d|r",
        REMIND_MORE = " (y %d más)",
        TOOLTIP = "%d reales por recoger",
        REMINDER_ON = "Recordatorio de saqueo activado.",
        REMINDER_OFF = "Recordatorio de saqueo desactivado. /reales recordatorio lo vuelve a activar.",
    },
    -- Portugués
    {
        SLASH = "/reais",
        SUMMARY = "|cff00ff00%d|r coletados · |cffffd100%d|r faltando · %d/%d",
        FILTER = "Só faltam",
        DUNGEON_LEFT = "(%d faltando)",
        NO_REALS = "(sem reais)",
        MANUAL = "(marcado à mão)",
        GOT = "+%d de %s. Faltam %d hoje em %s.",
        NONE = "%s não deu reais (provavelmente você já pegou hoje).",
        CAP = "|cffff4040Limite atingido:|r %d de %d reais. Gaste com Pix Xizzix ou perderá os próximos.",
        NEAR_CAP = "|cffff4040Atenção:|r você tem %d de %d reais. Gaste com Pix Xizzix antes do limite.",
        ENTER_LEFT = "Faltam %d reais hoje em %s. Digite /reais para ver quais chefes.",
        ENTER_DONE = "Não faltam reais hoje em %s.",
        CLEARED = "Lista de hoje apagada.",
        HELP = "/reais: abre ou fecha a janela. /reais reset: apaga a lista de hoje. /reais minimap: mostra ou oculta o ícone do minimapa. /reais lembrete: ativa ou desativa o lembrete de saque.",
        TIP = "Clique: abre ou fecha a janela.\nNa janela, clique em um chefe para marcá-lo à mão ou em uma masmorra para recolhê-la.",
        MINIMAP_ON = "Ícone do minimapa visível.",
        MINIMAP_OFF = "Ícone do minimapa oculto. /reais minimap o mostra de novo.",
        REMIND = "Saqueie %s |cff00ff00+%d|r",
        REMIND_MORE = " (e mais %d)",
        TOOLTIP = "%d reais para coletar",
        REMINDER_ON = "Lembrete de saque ativado.",
        REMINDER_OFF = "Lembrete de saque desativado. /reais lembrete o ativa de novo.",
    },
}

ns.L = TEXTS[ns.LANG]
