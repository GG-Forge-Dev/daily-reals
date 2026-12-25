-- DailyReals: marca qué jefes ya te dieron Tarnished Undermine Reals hoy
-- (Reales deslustrados de Minahonda). Textos en Locales.lua, jefes en Data.lua.
--
-- Cómo lo sabe: al saquear, el juego dice de qué cadáver sale cada hueco
-- (GetLootSourceInfo). Si coges reales de un jefe de la lista, queda cobrado;
-- si su botín no trae reales, queda "sin reales" (ya lo cobraste hoy). Acierta
-- aunque mueran varios jefes a la vez o los saquees en otro orden.
--
-- Rendimiento: no usa el registro de combate ni temporizadores repetitivos;
-- solo uno para el reinicio diario.
local ADDON, ns = ...
local L = ns.L

local PREFIX = "|cffe6b84dDailyReals|r: "
local ICON_DONE = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t"
local ICON_NONE = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:12|t"
local ICON_TODO = "|TInterface\\Buttons\\UI-CheckBox-Up:12|t"

local db
local lootSlots = {} -- hueco del botín -> lista de { id de PNJ, cantidad }
local lastTotal      -- reales en la moneda + reales sueltos en las bolsas
local frame          -- ventana principal (se crea al abrirla por primera vez)
local announcedFor   -- instancia de la que ya avisamos al entrar
local Refresh        -- se define más abajo
local toLoot = {}    -- id de PNJ -> true: jefe muerto con reales sin coger
local UpdateReminder -- se define más abajo
local inDungeon      -- dentro de una mazmorra o banda

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. msg)
end

-- En combate y en algunas instancias el cliente da valores "secretos" que un
-- addon no puede comparar ni usar como clave. Esos datos se ignoran.
local issecretvalue = _G.issecretvalue
local function Secret(v)
    return issecretvalue ~= nil and issecretvalue(v)
end

local function NpcIdFromGUID(guid)
    if Secret(guid) or type(guid) ~= "string" then return nil end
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
    wipe(toLoot)
    if UpdateReminder then UpdateReminder() end
end

-- Borra lo apuntado si ya pasó el reinicio diario y deja programado el siguiente.
-- Se llama antes de apuntar nada, para que un saqueo justo después del reinicio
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

-- Nombre oficial del jefe en el idioma del cliente (Data.lua).
local function BossName(boss)
    return boss[2]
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
        UpdateReminder()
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
-- Detección: solo por la ventana de botín
------------------------------------------------------------------------

-- Las mazmorras nuevas no traen id de instancia: se aprende al saquear a uno
-- de sus jefes, junto con el nombre que usa el cliente.
local function LearnDungeon(d)
    if d.instance then return end
    local name, _, _, _, _, _, _, instanceID = GetInstanceInfo()
    if instanceID then db.instances[instanceID] = d.key end
    if name and name ~= "" then db.dungeonNames[d.key] = name end
end

local function Credit(npcId, amount)
    local entry = ns.BY_NPC[npcId]
    if db.kills[npcId] == "got" then return end
    db.kills[npcId] = "got"
    db.gained[npcId] = amount
    UpdateReminder()
    local _, left = Count(entry.dungeon)
    Print(string.format(L.GOT, amount, BossName(entry.boss), left, DungeonName(entry.dungeon)))
    Refresh()
end

local function LinkId(link)
    if Secret(link) or not link then return nil end
    local kind, id = link:match("|H(%a+):(%d+)")
    return kind, tonumber(id)
end

local function IsRealSlot(slot)
    local kind, id = LinkId(GetLootSlotLink(slot))
    if (kind == "currency" and id == ns.CURRENCY_ID) or (kind == "item" and id == ns.REAL_ITEM_ID) then
        return true
    end
    local _, _, _, currencyID = GetLootSlotInfo(slot)
    return not Secret(currencyID) and currencyID == ns.CURRENCY_ID
end

-- Al abrir el botín: de qué jefes de la lista sale cada hueco. Los huecos con
-- reales se apuntan al cogerlos; un jefe que no trae reales ya se cobró hoy.
local function OnLootReady()
    wipe(lootSlots)
    if not GetLootSourceInfo then return end
    CheckReset()
    local seen, withReals = {}, {}
    for slot = 1, GetNumLootItems() do
        local real = IsRealSlot(slot)
        local sources = { GetLootSourceInfo(slot) } -- guid, cantidad, guid, cantidad...
        for i = 1, #sources, 2 do
            local npcId = NpcIdFromGUID(sources[i])
            if npcId and ns.BY_NPC[npcId] then
                seen[npcId] = true
                if real then
                    withReals[npcId] = true
                    lootSlots[slot] = lootSlots[slot] or {}
                    local qty = sources[i + 1]
                    table.insert(lootSlots[slot], { npcId, not Secret(qty) and tonumber(qty) or 1 })
                end
            end
        end
    end
    local changed
    for npcId in pairs(seen) do
        local entry = ns.BY_NPC[npcId]
        LearnDungeon(entry.dungeon)
        if not withReals[npcId] and db.kills[npcId] == nil then
            db.kills[npcId] = "none"
            Print(string.format(L.NONE, BossName(entry.boss)))
            changed = true
        end
    end
    if changed then
        UpdateReminder()
        Refresh()
    end
end

-- Al coger un hueco con reales: esos jefes quedan cobrados.
local function OnSlotCleared(slot)
    local list = lootSlots[slot]
    if not list then return end
    lootSlots[slot] = nil
    for _, source in ipairs(list) do Credit(source[1], source[2]) end
end

-- Solo para avisar cerca del tope.
local function OnRealsChanged()
    local total = TotalReals()
    if lastTotal and total > lastTotal then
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
    local inInstance, instanceType = IsInInstance()
    if not inInstance or (instanceType ~= "party" and instanceType ~= "raid") then return end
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

------------------------------------------------------------------------
-- Recordatorio de saqueo: jefes muertos con reales que aún no has cogido.
-- Sin registro de combate, el addon ve la muerte cuando el jefe es tu objetivo
-- (al acabar el combate) o le pasas el ratón por encima.
------------------------------------------------------------------------

local reminder -- aviso en pantalla (se crea la primera vez que hace falta)

local function CreateReminder()
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(1, 20)
    f:SetPoint("TOP", 0, -110)
    f:SetFrameStrata("LOW")
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_16")
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.icon:SetSize(16, 16)
    f.icon:SetPoint("LEFT")
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.text:SetPoint("LEFT", f.icon, "RIGHT", 4, 0)
    -- Late suave para que se vea sin molestar.
    local pulse = f:CreateAnimationGroup()
    pulse:SetLooping("BOUNCE")
    local fade = pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0.45)
    fade:SetDuration(1.2)
    f.pulse = pulse
    f:Hide()
    return f
end

function UpdateReminder()
    local first, count = nil, 0
    for npcId in pairs(toLoot) do
        if db.kills[npcId] ~= nil then
            toLoot[npcId] = nil -- ya cobrado, sin reales o marcado a mano
        else
            first, count = first or npcId, count + 1
        end
    end
    if count == 0 or db.noReminder then
        if reminder then
            reminder.pulse:Stop()
            reminder:Hide()
        end
        return
    end
    reminder = reminder or CreateReminder()
    local boss = ns.BY_NPC[first].boss
    local text = string.format(L.REMIND, BossName(boss), boss[3])
    if count > 1 then text = text .. string.format(L.REMIND_MORE, count - 1) end
    reminder.text:SetText(text)
    reminder:SetWidth(20 + reminder.text:GetStringWidth())
    reminder:Show()
    reminder.pulse:Play()
end

-- Jefe de la lista del que hoy aún no se sabe nada (ni cobrado, ni sin reales, ni
-- marcado a mano).
local function IsUncollected(npcId)
    return ns.BY_NPC[npcId] ~= nil and db.kills[npcId] == nil
end

-- Apunta un jefe muerto como pendiente de saquear y actualiza el aviso.
local function AddToLoot(npcId)
    if toLoot[npcId] then return end
    toLoot[npcId] = true
    UpdateReminder()
end

-- Id de PNJ de una unidad: por su GUID y, si el juego lo oculta, por su nombre.
local function UnitNpcId(unit)
    local npcId = NpcIdFromGUID(UnitGUID(unit))
    if npcId then return npcId end
    local name = UnitName(unit)
    if Secret(name) or not name then return nil end
    return ns.BY_NAME[name]
end

-- Muerto: UnitIsDead y, si viene oculto, la vida a cero. nil si no se puede saber.
local function UnitDead(unit)
    local dead = UnitIsDead(unit)
    if not Secret(dead) then return dead and true or false end
    local hp = UnitHealth(unit)
    if Secret(hp) then return nil end
    return hp == 0
end

-- Jefe de la lista, muerto y sin cobrar hoy. Devuelve su id o nil.
local function UnlootedBoss(unit)
    local npcId = UnitNpcId(unit)
    if not npcId or not IsUncollected(npcId) then return nil end
    if not UnitDead(unit) then return nil end
    return npcId
end

-- /reals debug: qué ve el addon de tu objetivo (para diagnosticar el recordatorio).
local function Debug()
    local function Show(v)
        if Secret(v) then return "|cffff4040<oculto>|r" end
        return tostring(v)
    end
    local npcId = UnitNpcId("target")
    local pending = 0
    for _ in pairs(toLoot) do pending = pending + 1 end
    Print(string.format("inDungeon=%s combate=%s recordatorio=%s",
        tostring(inDungeon), tostring(InCombatLockdown()), db.noReminder and "off" or "on"))
    Print(string.format("objetivo: guid=%s nombre=%s muerto=%s vida=%s",
        Show(UnitGUID("target")), Show(UnitName("target")), Show(UnitIsDead("target")), Show(UnitHealth("target"))))
    Print(string.format("id=%s en lista=%s estado=%s pendientes=%d",
        tostring(npcId), tostring(npcId and ns.BY_NPC[npcId] ~= nil), tostring(npcId and db.kills[npcId]),
        pending))
end

local function CheckUnit(unit)
    local npcId = UnlootedBoss(unit)
    if npcId then AddToLoot(npcId) end
end

-- Fin de un encuentro. Llega en claro aunque el juego oculte el nombre y el GUID
-- del cadáver: si el grupo ha derrotado a un jefe de la lista que hoy no has
-- cobrado, queda pendiente de saquear. Se reconoce por el id del encuentro y, si
-- no está en Data.lua, por su nombre.
local function OnEncounterEnd(encounterID, encounterName, _, _, success)
    if Secret(success) or success ~= 1 then return end
    local npcId = not Secret(encounterID) and ns.BY_ENCOUNTER[encounterID]
    if not npcId and type(encounterName) == "string" and not Secret(encounterName) then
        npcId = ns.BY_NAME[encounterName]
    end
    if npcId and IsUncollected(npcId) then AddToLoot(npcId) end
end

-- Línea en el tooltip del cadáver: cuántos reales tiene sin recoger.
local function OnTooltipUnit(tip)
    if db.noReminder or not tip.GetUnit then return end
    local _, unit = tip:GetUnit()
    if Secret(unit) or not unit then return end
    local npcId = UnlootedBoss(unit)
    if not npcId then return end
    tip:AddLine("|TInterface\\Icons\\INV_Misc_Coin_16:12|t " .. string.format(L.TOOLTIP, ns.BY_NPC[npcId].boss[3]), 1, 0.82, 0)
end

local function HookTooltip()
    if TooltipDataProcessor and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tip)
            if tip == GameTooltip then OnTooltipUnit(tip) end
        end)
    else
        GameTooltip:HookScript("OnTooltipSetUnit", OnTooltipUnit)
    end
end

local function ToggleReminder()
    db.noReminder = not db.noReminder or nil
    Print(db.noReminder and L.REMINDER_OFF or L.REMINDER_ON)
    UpdateReminder()
end

local function OnZoneChanged()
    local inInstance, instanceType = IsInInstance()
    inDungeon = inInstance and (instanceType == "party" or instanceType == "raid")
    if inInstance then
        C_Timer.After(2, AnnounceDungeon)
    else
        announcedFor = nil
        wipe(toLoot)
        UpdateReminder()
    end
end

-- Todos los eventos se registran una vez al cargar: el registro de combate no se
-- usa (en este cliente es una función protegida). El aviso de reales sin recoger
-- sale de ENCOUNTER_END; el ratón y el objetivo solo sirven de respaldo para los
-- jefes sin encuentro, porque dentro de las mazmorras el juego suele ocultar
-- quién es cada PNJ.
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, ...)
    if event == "LOOT_READY" or event == "LOOT_OPENED" then
        OnLootReady()
    elseif event == "LOOT_SLOT_CLEARED" then
        OnSlotCleared(...)
    elseif event == "CURRENCY_DISPLAY_UPDATE" or event == "BAG_UPDATE_DELAYED" then
        OnRealsChanged()
    elseif event == "PLAYER_ENTERING_WORLD" then
        lastTotal = TotalReals()
        CheckReset()
        OnZoneChanged()
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        OnZoneChanged()
    elseif event == "ENCOUNTER_END" then
        OnEncounterEnd(...)
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        if inDungeon then CheckUnit("mouseover") end
    elseif event == "PLAYER_TARGET_CHANGED" then
        if inDungeon then CheckUnit("target") end
    elseif event == "PLAYER_REGEN_ENABLED" then
        -- Al acabar el combate el jefe suele seguir de objetivo. Se mira otra vez
        -- un poco después por si el juego aún tenía sus datos ocultos.
        if inDungeon then
            CheckUnit("target")
            C_Timer.After(1.5, function() CheckUnit("target") end)
        end
    elseif event == "ADDON_LOADED" then
        if ... ~= ADDON then return end
        DailyRealsDB = DailyRealsDB or {}
        db = DailyRealsDB
        db.kills = db.kills or {}
        db.gained = db.gained or {}
        db.instances = db.instances or {}
        db.dungeonNames = db.dungeonNames or {}
        db.collapsed = db.collapsed or {}
        db.minimap = db.minimap or {}
        db.names = nil -- de la 0.3.0; ya no se usa
        CheckReset()
        CreateMinimapIcon()
        HookTooltip()
        self:UnregisterEvent("ADDON_LOADED")
        for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "CURRENCY_DISPLAY_UPDATE",
            "BAG_UPDATE_DELAYED", "LOOT_READY", "LOOT_OPENED", "LOOT_SLOT_CLEARED",
            "ENCOUNTER_END", "UPDATE_MOUSEOVER_UNIT", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED" }) do
            pcall(self.RegisterEvent, self, e) -- por si el cliente no tiene alguno
        end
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
    elseif msg == "reminder" or msg == "recordatorio" or msg == "lembrete" then
        ToggleReminder()
    elseif msg == "debug" then
        Debug()
    elseif msg == "?" or msg == "help" or msg == "ayuda" or msg == "ajuda" then
        Print(L.HELP)
    else
        Toggle()
    end
end
