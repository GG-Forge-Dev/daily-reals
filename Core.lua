-- RealesDiarios: marca qué jefes ya te dieron Reales deslustrados de Minahonda hoy.
-- Cómo lo sabe: cuando muere un jefe de la lista y en los 2 minutos siguientes te
-- suben los reales, lo marca como cobrado. Si muere y no te suben, lo marca como
-- "sin reales" (lo más probable es que ya lo hubieras cobrado hoy).
local ADDON, ns = ...

local PREFIX = "|cffe6b84dRealesDiarios|r: "
local WAIT_SECONDS = 120
local ICON_DONE = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t"
local ICON_NONE = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:14|t"
local ICON_TODO = "|TInterface\\Buttons\\UI-CheckBox-Up:14|t"

local db
local pending = {}   -- id de PNJ -> GetTime() de su muerte, esperando a ver si suben los reales
local lastTotal      -- reales en la moneda + reales sueltos en las bolsas
local frame          -- ventana principal (se crea al abrirla por primera vez)

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. msg)
end

local function NpcIdFromGUID(guid)
    if type(guid) ~= "string" then return nil end
    local unitType, _, _, _, _, npcId = strsplit("-", guid)
    if unitType ~= "Creature" and unitType ~= "Vehicle" then return nil end
    return tonumber(npcId)
end

local function CurrencyQuantity()
    if C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo then
        local info = C_CurrencyInfo.GetCurrencyInfo(ns.CURRENCY_ID)
        if info and info.quantity then return info.quantity end
    end
    return 0
end

local function TotalReals()
    local inBags = 0
    if C_Item and C_Item.GetItemCount then
        inBags = C_Item.GetItemCount(ns.REAL_ITEM_ID) or 0
    elseif GetItemCount then
        inBags = GetItemCount(ns.REAL_ITEM_ID) or 0
    end
    return CurrencyQuantity() + inBags
end

-- Borra lo apuntado cuando pasa el reinicio diario del servidor.
local function CheckReset()
    local now = GetServerTime()
    if db.resetAt and now >= db.resetAt then
        wipe(db.kills)
        wipe(db.gained)
        wipe(pending)
    end
    local untilReset = GetQuestResetTime and GetQuestResetTime() or 0
    if untilReset and untilReset > 0 then
        db.resetAt = now + untilReset
    end
end

-- Cuenta reales cobrados y pendientes (todos los jefes, o solo los de una mazmorra).
local function Count(dungeon)
    local got, left = 0, 0
    local list = dungeon and { dungeon } or ns.DUNGEONS
    for _, d in ipairs(list) do
        for _, boss in ipairs(d.bosses) do
            local state = db.kills[boss[1]]
            if state == "got" then
                got = got + (db.gained[boss[1]] or boss[3])
            elseif state == nil then
                left = left + boss[3]
            end
        end
    end
    return got, left
end

local function BossName(boss)
    return db.names[boss[1]] or boss[2]
end

------------------------------------------------------------------------
-- Ventana
------------------------------------------------------------------------

local LINE_HEIGHT = 18
local lines = {}

local function Refresh()
    if not frame or not frame:IsShown() then return end
    CheckReset()

    local got, left = Count()
    local have = CurrencyQuantity()
    frame.summary:SetText(string.format(
        "Hoy: |cff00ff00%d|r cobrados · |cffffd100%d|r por sacar\nTienes %d / %d", got, left, have, ns.CAP))

    local rows = {}
    for _, d in ipairs(ns.DUNGEONS) do
        local dGot, dLeft = Count(d)
        if not (db.onlyPending and dLeft == 0) then
            rows[#rows + 1] = { header = true, text = string.format(
                "|cffffd100%s|r  |cff999999(%d por sacar)|r", d.name, dLeft) }
            for _, boss in ipairs(d.bosses) do
                local state = db.kills[boss[1]]
                if not (db.onlyPending and state ~= nil) then
                    local text
                    if state == "got" then
                        text = string.format("%s |cff808080%s|r |cff00ff00+%d|r", ICON_DONE, BossName(boss), db.gained[boss[1]] or boss[3])
                    elseif state == "none" then
                        text = string.format("%s |cff808080%s (sin reales)|r", ICON_NONE, BossName(boss))
                    elseif state == "manual" then
                        text = string.format("%s |cff808080%s (marcado a mano)|r", ICON_DONE, BossName(boss))
                    else
                        text = string.format("%s %s |cffffd100%d|r", ICON_TODO, BossName(boss), boss[3])
                    end
                    rows[#rows + 1] = { npcId = boss[1], text = text }
                end
            end
        end
    end

    local child = frame.scroll:GetScrollChild()
    for i, row in ipairs(rows) do
        local line = lines[i]
        if not line then
            line = CreateFrame("Button", nil, child)
            line:SetHeight(LINE_HEIGHT)
            line:SetPoint("TOPLEFT", 0, -(i - 1) * LINE_HEIGHT)
            line:SetPoint("RIGHT", child, "RIGHT")
            line.text = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            line.text:SetPoint("LEFT")
            line.text:SetJustifyH("LEFT")
            line:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
            line:SetScript("OnClick", function(self)
                if not self.npcId then return end
                -- Clic: marca o desmarca a mano (útil para jefes que mataste antes de instalarlo).
                if db.kills[self.npcId] then
                    db.kills[self.npcId] = nil
                    db.gained[self.npcId] = nil
                else
                    db.kills[self.npcId] = "manual"
                end
                Refresh()
            end)
            lines[i] = line
        end
        line.npcId = row.npcId
        line.text:SetText(row.text)
        line.text:SetPoint("LEFT", row.header and 2 or 12, 0)
        line:EnableMouse(row.npcId ~= nil)
        line:Show()
    end
    for i = #rows + 1, #lines do lines[i]:Hide() end
    child:SetHeight(math.max(1, #rows * LINE_HEIGHT))
end

local function CreateMainFrame()
    local f = CreateFrame("Frame", "RealesDiariosFrame", UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(330, 440)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        db.pos = { point, relPoint, x, y }
    end)
    if db.pos then
        f:SetPoint(db.pos[1], UIParent, db.pos[2], db.pos[3], db.pos[4])
    else
        f:SetPoint("CENTER")
    end

    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.title:SetPoint("TOP", 0, -5)
    f.title:SetText("Reales de hoy")

    f.summary = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.summary:SetPoint("TOPLEFT", 14, -32)
    f.summary:SetJustifyH("LEFT")

    local check = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    check:SetSize(22, 22)
    check:SetPoint("TOPLEFT", 10, -66)
    check:SetChecked(db.onlyPending)
    check:SetScript("OnClick", function(self)
        db.onlyPending = self:GetChecked() and true or false
        Refresh()
    end)
    local checkLabel = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    checkLabel:SetPoint("LEFT", check, "RIGHT", 2, 0)
    checkLabel:SetText("Solo lo que me falta")

    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMLEFT", 14, 10)
    hint:SetText("Clic en un jefe: marcar o desmarcar a mano")

    local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -92)
    scroll:SetPoint("BOTTOMRIGHT", -32, 28)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(280, 1)
    scroll:SetScrollChild(child)
    f.scroll = scroll

    f:SetScript("OnShow", Refresh)
    tinsert(UISpecialFrames, "RealesDiariosFrame") -- se cierra con Escape
    f:Hide()
    return f
end

local function Toggle()
    frame = frame or CreateMainFrame()
    frame:SetShown(not frame:IsShown())
end

------------------------------------------------------------------------
-- Detección de jefes y reales
------------------------------------------------------------------------

local function MostRecentPending()
    local bestId, bestTime
    for id, t in pairs(pending) do
        if not bestTime or t > bestTime then bestId, bestTime = id, t end
    end
    return bestId
end

local function OnBossDied(npcId, localizedName)
    local entry = ns.BY_NPC[npcId]
    if not entry then return end
    if localizedName and localizedName ~= "" then db.names[npcId] = localizedName end
    if db.kills[npcId] then return end
    pending[npcId] = GetTime()
    C_Timer.After(WAIT_SECONDS, function()
        if pending[npcId] then
            pending[npcId] = nil
            if not db.kills[npcId] then
                db.kills[npcId] = "none"
                Print(BossName(entry.boss) .. ": no te ha dado reales (seguramente ya lo cobraste hoy).")
                Refresh()
            end
        end
    end)
end

local function OnRealsChanged()
    local total = TotalReals()
    if lastTotal and total > lastTotal then
        local gained = total - lastTotal
        local npcId = MostRecentPending()
        if npcId then
            pending[npcId] = nil
            db.kills[npcId] = "got"
            db.gained[npcId] = gained
            local entry = ns.BY_NPC[npcId]
            local dGot, dLeft = Count(entry.dungeon)
            Print(string.format("+%d de %s. En %s te quedan %d por sacar hoy.",
                gained, BossName(entry.boss), entry.dungeon.name, dLeft))
        end
        local have = CurrencyQuantity()
        if have >= ns.CAP - 10 then
            Print(string.format("|cffff4040Ojo:|r tienes %d de %d reales. Gástalos con Pix Xizzix o perderás los siguientes.", have, ns.CAP))
        end
        Refresh()
    end
    lastTotal = total
end

-- Al entrar en una mazmorra de la lista, dice qué te falta en ella.
local function AnnounceDungeon()
    local inInstance = IsInInstance()
    if not inInstance then return end
    local zone = GetRealZoneText() or ""
    for _, d in ipairs(ns.DUNGEONS) do
        if zone ~= "" and (zone == d.name or d.name:find(zone, 1, true) or zone:find(d.name, 1, true)) then
            local _, left = Count(d)
            if left > 0 then
                Print(string.format("En %s te quedan %d reales por sacar hoy. Escribe /reales para ver qué jefes.", d.name, left))
            else
                Print(string.format("En %s ya no te quedan reales hoy.", d.name))
            end
            return
        end
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= ADDON then return end
        RealesDiariosDB = RealesDiariosDB or {}
        db = RealesDiariosDB
        db.kills = db.kills or {}
        db.gained = db.gained or {}
        db.names = db.names or {}
        CheckReset()
        self:UnregisterEvent("ADDON_LOADED")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("ZONE_CHANGED_NEW_AREA")
        self:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
        self:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
        self:RegisterEvent("BAG_UPDATE_DELAYED")
        C_Timer.NewTicker(60, function() CheckReset(); Refresh() end)
    elseif event == "PLAYER_ENTERING_WORLD" then
        lastTotal = TotalReals()
        C_Timer.After(3, AnnounceDungeon)
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        C_Timer.After(3, AnnounceDungeon)
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        local _, subEvent, _, _, _, _, _, destGUID, destName = CombatLogGetCurrentEventInfo()
        if subEvent == "UNIT_DIED" or subEvent == "PARTY_KILL" then
            local npcId = NpcIdFromGUID(destGUID)
            if npcId and ns.BY_NPC[npcId] then OnBossDied(npcId, destName) end
        end
    elseif event == "CURRENCY_DISPLAY_UPDATE" or event == "BAG_UPDATE_DELAYED" then
        OnRealsChanged()
    end
end)

SLASH_REALESDIARIOS1 = "/reales"
SLASH_REALESDIARIOS2 = "/rd"
SlashCmdList.REALESDIARIOS = function(msg)
    msg = strlower(strtrim(msg or ""))
    if msg == "reset" then
        wipe(db.kills)
        wipe(db.gained)
        wipe(pending)
        Print("Lista de hoy borrada.")
        Refresh()
    elseif msg == "?" or msg == "ayuda" then
        Print("/reales abre o cierra la ventana. /reales reset borra la lista de hoy.")
    else
        Toggle()
    end
end
