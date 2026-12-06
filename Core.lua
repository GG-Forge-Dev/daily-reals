-- DailyReals: marca qué jefes ya te dieron Tarnished Undermine Reals hoy
-- (Reales deslustrados de Minahonda). Textos en Locales.lua, jefes en Data.lua.
--
-- Cómo lo sabe, de más a menos fiable:
-- 1. Al saquear, el juego dice de qué cadáver sale cada cosa (GetLootSourceInfo).
--    Si coges reales de un jefe de la lista, ese jefe queda cobrado. Es exacto
--    aunque mueran dos jefes a la vez o los saquees en otro orden.
-- 2. Si te suben los reales sin pasar por ahí y solo hay un jefe recién muerto,
--    se le apuntan a él. Con dos o más no se adivina.
-- 3. Si un jefe muere y en 2 minutos no te ha dado reales, queda "sin reales"
--    (lo más probable es que ya lo cobraras hoy). Si luego los saqueas, se corrige.
--
-- Rendimiento: el registro de combate y el botín solo se escuchan dentro de
-- mazmorras, y no hay temporizadores repetitivos: uno solo para el reinicio diario.
local ADDON, ns = ...
local L = ns.L

local PREFIX = "|cffe6b84dDailyReals|r: "
local WAIT_SECONDS = 120   -- tras la muerte de un jefe, cuánto esperar sus reales
local CREDIT_SECONDS = 5   -- cuánto puede tardar en subir el total tras saquear
local ICON_DONE = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t"
local ICON_NONE = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:12|t"
local ICON_TODO = "|TInterface\\Buttons\\UI-CheckBox-Up:12|t"

local db
local pending = {}   -- id de PNJ -> true mientras esperamos sus reales
local lootSlots = {} -- hueco del botín -> lista de { id de PNJ, cantidad }
local credited = 0   -- reales ya apuntados por el botín que aún no han subido el total
local creditToken = 0
local lastTotal      -- reales en la moneda + reales sueltos en las bolsas
local frame          -- ventana principal (se crea al abrirla por primera vez)
local announcedFor   -- instancia de la que ya avisamos al entrar
local Refresh        -- se define más abajo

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
        return info and info.quantity or 0
    elseif GetCurrencyInfo then
        local _, amount = GetCurrencyInfo(ns.CURRENCY_ID)
        return amount or 0
    end
    return 0
end

local ItemCount = (C_Item and C_Item.GetItemCount) or GetItemCount

local function TotalReals()
    return CurrencyQuantity() + (ItemCount and ItemCount(ns.REAL_ITEM_ID) or 0)
end

------------------------------------------------------------------------
-- Reinicio diario
------------------------------------------------------------------------

local scheduledFor -- hora del reinicio para la que ya hay temporizador

local function ClearDay()
    wipe(db.kills)
    wipe(db.gained)
    wipe(pending)
end

-- Borra lo apuntado si ya pasó el reinicio diario y deja programado el siguiente.
-- Se llama antes de apuntar nada, para que una muerte justo después del reinicio
-- no se borre luego.
local function CheckReset()
    local now = GetServerTime()
    if db.resetAt and now >= db.resetAt then ClearDay() end
    local left = GetQuestResetTime and GetQuestResetTime() or 0
    if not left or left <= 0 then return end
    local at = now + left
    db.resetAt = at
    if scheduledFor and math.abs(scheduledFor - at) <= 60 then return end
    scheduledFor = at
    C_Timer.After(left + 2, function()
        if scheduledFor ~= at then return end
        scheduledFor = nil
        CheckReset()
        Refresh()
    end)
end

------------------------------------------------------------------------
-- Cuentas y nombres
------------------------------------------------------------------------

-- Reales cobrados y pendientes (de todos los jefes, o solo de una mazmorra).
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

-- Nombres tal como los da el cliente, aprendidos al matar a cada jefe.
local function BossName(boss)
    return db.names[boss[1]] or boss[2]
end

local function DungeonName(d)
    return db.dungeonNames[d.key] or d.name
end

------------------------------------------------------------------------
-- Ventana: pequeña, sin plantillas pesadas, redimensionable desde la esquina.
------------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local LINE_HEIGHT = 14
local HEADER = 36 -- alto de la cabecera (título y resumen)
local lines = {}
local rows = {} -- se reutiliza en cada refresco

local function LineOnClick(self)
    if self.npcId then
        -- Marca o desmarca a mano (útil para jefes que mataste antes de instalarlo).
        if db.kills[self.npcId] then
            db.kills[self.npcId] = nil
            db.gained[self.npcId] = nil
        else
            db.kills[self.npcId] = "manual"
        end
    elseif self.key then
        db.collapsed[self.key] = not db.collapsed[self.key] or nil
    end
    Refresh()
end

local function AddRow(i, text, npcId, key)
    local row = rows[i] or {}
    rows[i] = row
    row.text, row.npcId, row.key = text, npcId, key
end

local function BossText(boss)
    local state = db.kills[boss[1]]
    if state == "got" then
        return string.format("%s |cff808080%s|r |cff00ff00+%d|r", ICON_DONE, BossName(boss), db.gained[boss[1]] or boss[3])
    elseif state == "none" then
        return string.format("%s |cff808080%s %s|r", ICON_NONE, BossName(boss), L.NO_REALS)
    elseif state == "manual" then
        return string.format("%s |cff808080%s %s|r", ICON_DONE, BossName(boss), L.MANUAL)
    end
    return string.format("%s %s |cffffd100%d|r", ICON_TODO, BossName(boss), boss[3])
end

-- Lo que se ve de la lista no puede pasar del final al cambiar de tamaño.
local function ClampScroll(scroll)
    local max = math.max(0, scroll:GetScrollChild():GetHeight() - scroll:GetHeight())
    scroll:SetVerticalScroll(math.min(math.max(scroll:GetVerticalScroll(), 0), max))
end

function Refresh()
    if not frame or not frame:IsShown() then return end
    CheckReset()

    local got, left = Count()
    frame.summary:SetText(string.format(L.SUMMARY, got, left, CurrencyQuantity(), ns.CAP))

    local n = 0
    for _, d in ipairs(ns.DUNGEONS) do
        local _, dLeft = Count(d)
        if not (db.onlyPending and dLeft == 0) then
            local folded = db.collapsed[d.key]
            n = n + 1
            AddRow(n, string.format("%s |cffffd100%s|r |cff999999" .. L.DUNGEON_LEFT .. "|r",
                folded and "+" or "-", DungeonName(d), dLeft), nil, d.key)
            if not folded then
                for _, boss in ipairs(d.bosses) do
                    if not (db.onlyPending and db.kills[boss[1]] ~= nil) then
                        n = n + 1
                        AddRow(n, BossText(boss), boss[1], nil)
                    end
                end
            end
        end
    end

    local child = frame.scroll:GetScrollChild()
    child:SetWidth(frame.scroll:GetWidth())
    for i = 1, n do
        local row, line = rows[i], lines[i]
        if not line then
            line = CreateFrame("Button", nil, child)
            line:SetHeight(LINE_HEIGHT)
            line:SetPoint("TOPLEFT", 0, -(i - 1) * LINE_HEIGHT)
            line:SetPoint("RIGHT", child, "RIGHT")
            line.text = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            line.text:SetPoint("RIGHT", -2, 0)
            line.text:SetJustifyH("LEFT")
            line.text:SetWordWrap(false)
            line:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
            line:SetScript("OnClick", LineOnClick)
            lines[i] = line
        end
        line.npcId, line.key = row.npcId, row.key
        line.text:SetText(row.text)
        line.text:SetPoint("LEFT", row.npcId and 10 or 0, 0)
        line:Show()
    end
    for i = n + 1, #lines do lines[i]:Hide() end
    child:SetHeight(math.max(1, n * LINE_HEIGHT))
    ClampScroll(frame.scroll)
end

local function SavePlace(self)
    local point, _, relPoint, x, y = self:GetPoint()
    db.pos = { point, relPoint, x, y }
    db.size = { self:GetWidth(), self:GetHeight() }
end

local function CreateMainFrame()
    local f = CreateFrame("Frame", "DailyRealsFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(db.size and db.size[1] or 220, db.size and db.size[2] or 280)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:SetResizable(true)
    if f.SetResizeBounds then
        f:SetResizeBounds(180, 100, 420, 700)
    else
        f:SetMinResize(180, 100)
        f:SetMaxResize(420, 700)
    end
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePlace(self)
    end)
    if db.pos then
        f:SetPoint(db.pos[1], UIParent, db.pos[2], db.pos[3], db.pos[4])
    else
        f:SetPoint("CENTER")
    end
    f:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    f:SetBackdropColor(0, 0, 0, 0.8)
    f:SetBackdropBorderColor(0.6, 0.6, 0.6, 0.9)

    -- Logo de GG Forge de fondo, muy tenue. Solo se carga con la ventana abierta.
    local logo = f:CreateTexture(nil, "BORDER")
    logo:SetPoint("CENTER", 0, -HEADER / 2)
    logo:SetAlpha(0.1)
    logo:SetSize(160, 160)

    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(MEDIA .. "Icon")
    icon:SetSize(14, 14)
    icon:SetPoint("TOPLEFT", 6, -5)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("LEFT", icon, "RIGHT", 4, 0)
    title:SetText("DailyReals")

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", 1, 1)

    local filterLabel = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    filterLabel:SetPoint("RIGHT", close, "LEFT", -2, 0)
    filterLabel:SetText(L.FILTER)
    local filter = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    filter:SetSize(16, 16)
    filter:SetPoint("RIGHT", filterLabel, "LEFT", 0, 0)
    filter:SetChecked(db.onlyPending)
    filter:SetScript("OnClick", function(self)
        db.onlyPending = self:GetChecked() and true or false
        Refresh()
    end)

    f.summary = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.summary:SetPoint("TOPLEFT", 8, -21)
    f.summary:SetPoint("RIGHT", -8, 0)
    f.summary:SetJustifyH("LEFT")
    f.summary:SetWordWrap(false)

    -- Lista con rueda del ratón, sin barra: ocupa menos.
    local scroll = CreateFrame("ScrollFrame", nil, f)
    scroll:SetPoint("TOPLEFT", 6, -HEADER)
    scroll:SetPoint("BOTTOMRIGHT", -6, 8)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(1, 1)
    scroll:SetScrollChild(child)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        self:SetVerticalScroll(self:GetVerticalScroll() - delta * LINE_HEIGHT * 3)
        ClampScroll(self)
    end)
    scroll:SetScript("OnSizeChanged", function(self, w, h)
        child:SetWidth(w)
        logo:SetSize(math.min(w, h) * 0.8, math.min(w, h) * 0.8)
        ClampScroll(self)
    end)
    f.scroll = scroll

    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        f:StopMovingOrSizing()
        SavePlace(f)
    end)

    f:SetScript("OnShow", function()
        logo:SetTexture(MEDIA .. "Logo")
        Refresh()
    end)
    f:SetScript("OnHide", function() logo:SetTexture(nil) end)
    tinsert(UISpecialFrames, "DailyRealsFrame") -- se cierra con Escape
    f:Hide()
    return f
end

local function Toggle()
    frame = frame or CreateMainFrame()
    frame:SetShown(not frame:IsShown())
end

------------------------------------------------------------------------
-- Icono del minimapa (LibDBIcon: lo recogen los addons que agrupan iconos)
------------------------------------------------------------------------

local function MinimapLibs()
    local stub = _G.LibStub
    if not stub then return nil, nil end
    return stub:GetLibrary("LibDataBroker-1.1", true), stub:GetLibrary("LibDBIcon-1.0", true)
end

local function CreateMinimapIcon()
    local ldb, dbicon = MinimapLibs()
    if not ldb or not dbicon then return end
    local launcher = ldb:NewDataObject(ADDON, {
        type = "launcher",
        text = ADDON,
        icon = MEDIA .. "Icon",
        OnClick = Toggle,
        OnTooltipShow = function(tip)
            local got, left = Count()
            tip:AddLine(ADDON)
            tip:AddLine(string.format(L.SUMMARY, got, left, CurrencyQuantity(), ns.CAP), 1, 1, 1)
            tip:AddLine(L.TIP, 0.8, 0.8, 0.8, true)
            tip:AddLine("GG Forge · gg-forge.com", 0.5, 0.5, 0.5)
        end,
    })
    dbicon:Register(ADDON, launcher, db.minimap)
end

local function ToggleMinimapIcon()
    local _, dbicon = MinimapLibs()
    if not dbicon then return end
    db.minimap.hide = not db.minimap.hide or nil
    if db.minimap.hide then
        dbicon:Hide(ADDON)
        Print(L.MINIMAP_OFF)
    else
        dbicon:Show(ADDON)
        Print(L.MINIMAP_ON)
    end
end

------------------------------------------------------------------------
-- Detección de jefes y reales
------------------------------------------------------------------------

local function Credit(npcId, amount)
    local entry = ns.BY_NPC[npcId]
    if not entry or db.kills[npcId] == "got" then return end
    CheckReset()
    pending[npcId] = nil
    db.kills[npcId] = "got"
    db.gained[npcId] = amount
    local _, left = Count(entry.dungeon)
    Print(string.format(L.GOT, amount, BossName(entry.boss), left, DungeonName(entry.dungeon)))
    Refresh()
end

local function OnBossDied(npcId, localizedName)
    local entry = ns.BY_NPC[npcId]
    CheckReset()
    if localizedName and localizedName ~= "" then db.names[npcId] = localizedName end
    -- Las mazmorras nuevas no traen id de instancia: se aprende aquí, con el
    -- nombre que usa el cliente (el de Data.lua es una traducción propia).
    local d = entry.dungeon
    if not d.instance then
        local name, _, _, _, _, _, _, instanceID = GetInstanceInfo()
        if instanceID then db.instances[instanceID] = d.key end
        if name and name ~= "" then db.dungeonNames[d.key] = name end
    end
    if db.kills[npcId] or pending[npcId] then return end
    pending[npcId] = true
    C_Timer.After(WAIT_SECONDS, function()
        if not pending[npcId] then return end
        pending[npcId] = nil
        if db.kills[npcId] then return end
        db.kills[npcId] = "none"
        Print(string.format(L.NONE, BossName(entry.boss)))
        Refresh()
    end)
end

local function LinkId(link)
    if not link then return nil end
    local kind, id = link:match("|H(%a+):(%d+)")
    return kind, tonumber(id)
end

local function IsRealSlot(slot)
    local kind, id = LinkId(GetLootSlotLink(slot))
    if (kind == "currency" and id == ns.CURRENCY_ID) or (kind == "item" and id == ns.REAL_ITEM_ID) then
        return true
    end
    local _, _, _, currencyID = GetLootSlotInfo(slot)
    return currencyID == ns.CURRENCY_ID
end

-- Al abrir el botín: qué huecos llevan reales y de qué jefes salen.
local function OnLootReady()
    wipe(lootSlots)
    if not GetLootSourceInfo then return end
    for slot = 1, GetNumLootItems() do
        if IsRealSlot(slot) then
            local sources = { GetLootSourceInfo(slot) } -- guid, cantidad, guid, cantidad...
            for i = 1, #sources, 2 do
                local npcId = NpcIdFromGUID(sources[i])
                if npcId and ns.BY_NPC[npcId] then
                    lootSlots[slot] = lootSlots[slot] or {}
                    table.insert(lootSlots[slot], { npcId, tonumber(sources[i + 1]) or 1 })
                end
            end
        end
    end
end

-- Al coger un hueco con reales: esos jefes quedan cobrados.
local function OnSlotCleared(slot)
    local list = lootSlots[slot]
    if not list then return end
    lootSlots[slot] = nil
    for _, source in ipairs(list) do
        credited = credited + source[2]
        Credit(source[1], source[2])
    end
    -- Si el total no llega a subir (tope alcanzado), que no se quede contando.
    creditToken = creditToken + 1
    local token = creditToken
    C_Timer.After(CREDIT_SECONDS, function()
        if token == creditToken then credited = 0 end
    end)
end

local function OnRealsChanged()
    local total = TotalReals()
    if lastTotal and total > lastTotal then
        local gain = total - lastTotal
        -- Lo que ya se apuntó por el botín no se vuelve a repartir.
        local free = gain - credited
        credited = math.max(0, credited - gain)
        if free > 0 then
            local only, count = nil, 0
            for id in pairs(pending) do only, count = id, count + 1 end
            if count == 1 then Credit(only, free) end
        end
        local have = CurrencyQuantity()
        if have >= ns.CAP then
            Print(string.format(L.CAP, have, ns.CAP))
        elseif have >= ns.CAP - 10 then
            Print(string.format(L.NEAR_CAP, have, ns.CAP))
        end
        Refresh()
    end
    lastTotal = total
end

-- Mazmorras de la lista en las que estás ahora (las dos Cumbres comparten mapa).
local function DungeonsHere()
    local name, _, _, _, _, _, _, instanceID = GetInstanceInfo()
    local found = {}
    for _, d in ipairs(ns.DUNGEONS) do
        if (d.instance and d.instance == instanceID) or (instanceID and db.instances[instanceID] == d.key) then
            found[#found + 1] = d
        end
    end
    if #found == 0 then
        local zone = GetRealZoneText() or name or ""
        for _, d in ipairs(ns.DUNGEONS) do
            if zone ~= "" and (zone == d.name or zone == DungeonName(d)) then found[#found + 1] = d end
        end
    end
    return found, instanceID
end

-- Al entrar en una mazmorra de la lista, dice qué te falta en ella. Una vez por entrada.
local function AnnounceDungeon()
    if not IsInInstance() then return end
    CheckReset()
    local found, instanceID = DungeonsHere()
    if #found == 0 or announcedFor == instanceID then return end
    announcedFor = instanceID
    for _, d in ipairs(found) do
        local _, left = Count(d)
        if left > 0 then
            Print(string.format(L.ENTER_LEFT, left, DungeonName(d)))
        else
            Print(string.format(L.ENTER_DONE, DungeonName(d)))
        end
    end
end

local events = CreateFrame("Frame")

-- Solo se escuchan dentro de mazmorras. pcall por si el cliente no tiene alguno.
local INSTANCE_EVENTS = { "COMBAT_LOG_EVENT_UNFILTERED", "LOOT_READY", "LOOT_OPENED", "LOOT_SLOT_CLEARED" }

local function UpdateZone()
    local inInstance, instanceType = IsInInstance()
    local on = inInstance and (instanceType == "party" or instanceType == "raid")
    for _, e in ipairs(INSTANCE_EVENTS) do
        if on then pcall(events.RegisterEvent, events, e) else events:UnregisterEvent(e) end
    end
    if not inInstance then announcedFor = nil end
    if on then C_Timer.After(2, AnnounceDungeon) end
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, ...)
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        local _, subEvent, _, _, _, _, _, destGUID, destName = CombatLogGetCurrentEventInfo()
        -- UNIT_DIED basta: PARTY_KILL llega para la misma muerte.
        if subEvent == "UNIT_DIED" then
            local npcId = NpcIdFromGUID(destGUID)
            if npcId and ns.BY_NPC[npcId] then OnBossDied(npcId, destName) end
        end
    elseif event == "CURRENCY_DISPLAY_UPDATE" or event == "BAG_UPDATE_DELAYED" then
        OnRealsChanged()
    elseif event == "LOOT_READY" or event == "LOOT_OPENED" then
        OnLootReady()
    elseif event == "LOOT_SLOT_CLEARED" then
        OnSlotCleared(...)
    elseif event == "PLAYER_ENTERING_WORLD" then
        lastTotal = TotalReals()
        CheckReset()
        UpdateZone()
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        UpdateZone()
    elseif event == "ADDON_LOADED" then
        if ... ~= ADDON then return end
        DailyRealsDB = DailyRealsDB or {}
        db = DailyRealsDB
        db.kills = db.kills or {}
        db.gained = db.gained or {}
        db.names = db.names or {}
        db.instances = db.instances or {}
        db.dungeonNames = db.dungeonNames or {}
        db.collapsed = db.collapsed or {}
        db.minimap = db.minimap or {}
        CheckReset()
        CreateMinimapIcon()
        self:UnregisterEvent("ADDON_LOADED")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("ZONE_CHANGED_NEW_AREA")
        self:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
        self:RegisterEvent("BAG_UPDATE_DELAYED")
    end
end)

-- /dailyreals y /reals siempre; además /reales o /reais si el cliente está en ese idioma.
SLASH_DAILYREALS1 = "/dailyreals"
SLASH_DAILYREALS2 = "/reals"
if L.SLASH ~= "/reals" then SLASH_DAILYREALS3 = L.SLASH end
SlashCmdList.DAILYREALS = function(msg)
    if not db then return end
    msg = strlower(strtrim(msg or ""))
    if msg == "reset" then
        ClearDay()
        Print(L.CLEARED)
        Refresh()
    elseif msg == "minimap" then
        ToggleMinimapIcon()
    elseif msg == "?" or msg == "help" or msg == "ayuda" or msg == "ajuda" then
        Print(L.HELP)
    else
        Toggle()
    end
end
