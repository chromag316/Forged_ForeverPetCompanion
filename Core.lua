local addonName, ns = ...

-- The pet window: who the pet is, its experience, and its combat stats.

local TITLE = "|cfff07d30Forged|r Forever Pet Companion"
local COMMANDS = "/fpet [show, hide, lock, unlock, reset]"

-- The text uses the fonts of the game's tooltips, so it has their size.
local WIDTH = 250       -- at least; a long title makes the window wider
local MARGIN = 8
local TITLE_GAP = 16    -- at least, between the name and the text right of it
local ICON_ROOM = 28    -- right of the window, for the happiness icon
local ROW = 17          -- height of a stat row
local STATS_TOP = 30    -- where the stats start without the hunter pet lines
local HUNTER_LINES = 43 -- height of loyalty, training points and experience

local DEFAULTS = {
    point = "CENTER", relativePoint = "CENTER", x = 0, y = -180,
    locked = false, hidden = false,
}

-- The classes with a pet to show.
local PET_CLASSES = { HUNTER = true, WARLOCK = true }

local db
local window
local statRows = {}

local function Print(text)
    print(TITLE .. ": " .. text)
end

------------------------------------------------------------------------
-- Showing the numbers
------------------------------------------------------------------------

local function UpdateHunterLines()
    local loyalty = ns.Loyalty()
    if loyalty then window.loyalty:SetText(loyalty) end

    local points = ns.TrainingPoints()
    if points then
        local color = points > 0 and "ff33e633" or points < 0 and "ffff3333" or "ffffffff"
        window.points:SetText(("TP |c%s%d|r"):format(color, points))
    end

    local current, needed = ns.Experience()
    if current then
        window.xp:SetMinMaxValues(0, needed > 0 and needed or 1)
        window.xp:SetValue(needed > 0 and current or 0)
        window.xp.text:SetText(needed > 0 and ("XP %d/%d"):format(current, needed) or "Max Level")
    end
end

-- Makes room for the title and the text right of it.
local function FitWidth(isHunterPet)
    local right = isHunterPet and window.loyalty or window.level
    local text = window.title:GetUnboundedStringWidth() + right:GetUnboundedStringWidth()
    window:SetWidth(math.max(WIDTH, MARGIN + math.ceil(text) + TITLE_GAP + MARGIN))
end

-- Lays the window out for a hunter pet, another pet, or no pet.
local function Layout(hasPet, isHunterPet)
    window.loyalty:SetShown(isHunterPet)
    window.points:SetShown(isHunterPet)
    window.xpFrame:SetShown(isHunterPet)
    -- The level is below the name, or right of it when there's no loyalty there.
    window.level:ClearAllPoints()
    if isHunterPet then
        window.level:SetPoint("TOPLEFT", MARGIN, -29)
    else
        window.level:SetPoint("TOPRIGHT", -MARGIN, -11)
    end
    -- Keeps the happiness icon on the screen too.
    window:SetClampRectInsets(0, isHunterPet and ICON_ROOM or 0, 0, 0)

    local top = STATS_TOP + (isHunterPet and HUNTER_LINES or 0)
    for i, row in ipairs(statRows) do
        row:SetShown(hasPet)
        local y = -(top + (i - 1) * ROW)
        row:SetPoint("TOPLEFT", MARGIN, y)
        row:SetPoint("TOPRIGHT", -MARGIN, y)
    end
    window:SetHeight(hasPet and top + #statRows * ROW + MARGIN or STATS_TOP + 4)
end

-- Forgets the last pet's numbers, so they can't be shown for a new pet.
local function Clear()
    window.title:SetText("")
    window.level:SetText("")
    window.loyalty:SetText("")
    window.points:SetText("")
    window.xp:SetValue(0)
    window.xp.text:SetText("")
    for _, row in ipairs(statRows) do
        row.value:SetText("-")
        row.lines = nil
    end
end

local function Update()
    if not window:IsShown() then return end
    local hasPet = UnitExists("pet")
    local isHunterPet = hasPet and ns.IsHunterPet()
    Layout(hasPet, isHunterPet)
    if not hasPet then
        window.title:SetText("No active pet")
        window.level:SetText("")
        FitWidth(false)
        return
    end

    local title, level = ns.PetTitle()
    if title then
        window.title:SetText(title)
        window.level:SetText(level)
    end
    if isHunterPet then UpdateHunterLines() end
    FitWidth(isHunterPet)
    for _, row in ipairs(statRows) do
        local text, lines = row.stat.read()
        if text then
            row.value:SetText(text)
            row.lines = lines
        end
        if GameTooltip:IsOwned(row) then row:ShowTooltip() end
    end
end

-- Several events arrive at once when a buff lands: update once, next frame.
local queued = false
local function QueueUpdate()
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        queued = false
        Update()
    end)
end

------------------------------------------------------------------------
-- The window
------------------------------------------------------------------------

local function ApplyPosition()
    window:ClearAllPoints()
    window:SetPoint(db.point, UIParent, db.relativePoint, db.x, db.y)
end

local function ResetPosition()
    for _, key in ipairs({ "point", "relativePoint", "x", "y" }) do
        db[key] = DEFAULTS[key]
    end
    ApplyPosition()
end

-- Locked, the window lets clicks through to the game world.
local function SetLocked(locked)
    db.locked = locked
    window:SetMouseClickEnabled(not locked)
end

-- Clicking the happiness icon opens the pet page of the character window by
-- clicking the game's own buttons, through Blizzard's click code. Calling
-- ToggleCharacter from here would taint it: opening the window also updates
-- the player's health text, and addon code may not touch that number.
local OPEN_WINDOW = "/click CharacterMicroButton"
local OPEN_PET_TAB = "/click PaperDollSidebarTab4"

-- Sets up what the click does, right before it happens.
local function PreparePetPageClick(button)
    button:SetAttribute("macrotext", "")
    if InCombatLockdown() then
        Print("the character window can't be opened from here in combat.")
    elseif CharacterStatsPanePetScrollBox:IsVisible() then
        button:SetAttribute("macrotext", OPEN_WINDOW)   -- closes it again
    elseif PaperDollFrame:IsVisible() then
        button:SetAttribute("macrotext", OPEN_PET_TAB)
    else
        button:SetAttribute("macrotext", OPEN_WINDOW .. "\n" .. OPEN_PET_TAB)
    end
end

-- An invisible button on the happiness icon, shown and hidden with it.
local function CreatePetPageButton()
    local button = CreateFrame("Button", nil, PetFrameHappiness, "InsecureActionButtonTemplate")
    button:SetAllPoints()
    button:RegisterForClicks("LeftButtonUp")
    button:SetAttribute("useOnKeyDown", false)
    button:SetAttribute("type", "macro")
    -- Not OnClick: that one is Blizzard's, and has to stay so.
    button:SetScript("PreClick", PreparePetPageClick)
    -- It only takes clicks: hovering reaches the icon, for the game's tooltip.
    button:SetMouseMotionEnabled(false)
    window.petPageButton = button
end

-- The game's own happiness icon, moved from the pet frame to just outside the
-- window's top right corner, and back while the window is hidden. The game keeps updating it,
-- and hides it without a hunter pet.
local function PlaceHappinessIcon(inWindow)
    local icon = PetFrameHappiness
    icon:SetParent(inWindow and window or PetFrame)
    icon:ClearAllPoints()
    if inWindow then
        icon:SetPoint("TOPLEFT", window, "TOPRIGHT", 2, -2)
    else
        icon:SetPoint("LEFT", PetFrame, "RIGHT", 0, -4)   -- where the game has it
    end
    window.petPageButton:SetShown(inWindow)
end

local function SetHidden(hidden)
    db.hidden = hidden
    window:SetShown(not hidden)
    PlaceHappinessIcon(not hidden)
    Update()
end

local function Backdrop(frame, size)
    frame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = size, edgeSize = size,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    frame:SetBackdropColor(0, 0, 0, 0.5)
    frame:SetBackdropBorderColor(0.7, 0.7, 0.7, 1)
end

local function CreateExperienceBar()
    local frame = CreateFrame("Frame", nil, window, "BackdropTemplate")
    frame:SetPoint("TOPLEFT", 6, -47)
    frame:SetPoint("TOPRIGHT", -6, -47)
    frame:SetHeight(23)
    Backdrop(frame, 8)

    local bar = CreateFrame("StatusBar", nil, frame)
    bar:SetPoint("TOPLEFT", 3, -4)
    bar:SetPoint("BOTTOMRIGHT", -4, 4)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(0.25, 0.45, 0.9)
    bar.text = bar:CreateFontString(nil, "OVERLAY", "GameTooltipText")
    bar.text:SetPoint("CENTER", 0, 1)
    window.xpFrame, window.xp = frame, bar
end

local function ShowStatTooltip(row)
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(row.stat.label, 1, 1, 1)
    if row.lines then
        for _, line in ipairs(row.lines) do
            GameTooltip:AddDoubleLine(line[1], line[2], 1, 0.82, 0, 1, 1, 1)
        end
    else
        GameTooltip:AddLine("The game isn't sharing this value right now.", 1, 0.82, 0, true)
    end
    GameTooltip:Show()
end

local function CreateStatRow(stat)
    local row = CreateFrame("Frame", nil, window)
    row:SetHeight(ROW)
    row.stat = stat
    local label = row:CreateFontString(nil, "ARTWORK", "GameTooltipText")
    label:SetPoint("LEFT")
    label:SetText(stat.label .. ":")
    row.value = row:CreateFontString(nil, "ARTWORK", "GameTooltipText")
    row.value:SetPoint("RIGHT")
    row.ShowTooltip = ShowStatTooltip
    row:SetScript("OnEnter", ShowStatTooltip)
    row:SetScript("OnLeave", GameTooltip_Hide)
    -- Hovering shows the tooltip; clicks go to the window, to drag it.
    row:SetMouseMotionEnabled(true)
    row:SetMouseClickEnabled(false)
    return row
end

local function CreateWindow()
    window = CreateFrame("Frame", "ForgedForeverPetCompanionFrame", UIParent, "BackdropTemplate")
    window:SetSize(WIDTH, STATS_TOP)
    Backdrop(window, 16)
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        self:SetUserPlaced(false)   -- the addon remembers the position itself
        local point, _, relativePoint, x, y = self:GetPoint(1)
        db.point, db.relativePoint, db.x, db.y = point, relativePoint, x, y
    end)

    window.title = window:CreateFontString(nil, "ARTWORK", "GameTooltipHeaderText")
    window.title:SetTextColor(NORMAL_FONT_COLOR:GetRGB())
    window.title:SetPoint("TOPLEFT", MARGIN, -9)
    window.level = window:CreateFontString(nil, "ARTWORK", "GameTooltipText")

    window.loyalty = window:CreateFontString(nil, "ARTWORK", "GameTooltipText")
    window.loyalty:SetTextColor(GRAY_FONT_COLOR:GetRGB())
    window.loyalty:SetPoint("TOPRIGHT", -MARGIN, -11)   -- on the line of the larger title
    window.points = window:CreateFontString(nil, "ARTWORK", "GameTooltipText")
    window.points:SetPoint("TOPRIGHT", -MARGIN, -29)

    CreateExperienceBar()
    for i, stat in ipairs(ns.STATS) do
        statRows[i] = CreateStatRow(stat)
    end
end

------------------------------------------------------------------------
-- Slash command
------------------------------------------------------------------------

local commands = {
    show = function() SetHidden(false) end,
    hide = function()
        SetHidden(true)
        Print("hidden. /fpet show brings it back.")
    end,
    lock = function()
        SetLocked(true)
        Print("locked.")
    end,
    unlock = function()
        SetLocked(false)
        Print("unlocked, drag it with the left mouse button.")
    end,
    reset = function()
        ResetPosition()
        Print("position reset.")
    end,
}

local function OnSlash(message)
    if not window then
        Print("only hunters and warlocks have a pet to show.")
        return
    end
    local command = commands[strtrim(message):lower()]
    if command then command() else Print(COMMANDS) end
end

------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------

local events = CreateFrame("Frame")

-- Anything that can change what the window shows.
local function RegisterUpdates()
    for _, event in ipairs({
        "PLAYER_ENTERING_WORLD", "PET_STATS_UPDATE", "PET_UI_UPDATE", "LOCALPLAYER_PET_RENAMED",
        "PLAYER_REGEN_ENABLED",   -- numbers hidden in combat are back
    }) do
        events:RegisterEvent(event)
    end
    for _, event in ipairs({
        "UNIT_LEVEL", "UNIT_PET", "UNIT_PET_EXPERIENCE", "UNIT_PET_TRAINING_POINTS",
        "UNIT_NAME_UPDATE", "UNIT_DAMAGE", "UNIT_ATTACK_POWER", "UNIT_ATTACK_SPEED",
        "UNIT_RESISTANCES", "UNIT_AURA",
    }) do
        events:RegisterUnitEvent(event, "player", "pet")
    end
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= addonName then return end
        self:UnregisterEvent("ADDON_LOADED")
        SLASH_FORGEDFOREVERPET1 = "/fpet"
        SlashCmdList.FORGEDFOREVERPET = OnSlash
        if not PET_CLASSES[UnitClassBase("player")] then return end

        ForgedForeverPetCompanionCharDB = ForgedForeverPetCompanionCharDB or {}
        db = ForgedForeverPetCompanionCharDB
        for key, value in pairs(DEFAULTS) do
            if db[key] == nil then db[key] = value end
        end
        CreateWindow()
        CreatePetPageButton()
        Clear()
        ApplyPosition()
        SetLocked(db.locked)
        RegisterUpdates()
        SetHidden(db.hidden)
        ns.CreateBuffs()
        return
    end
    if event == "UNIT_PET" then
        Clear()
        ns.RefreshBuffs()
    end
    QueueUpdate()
end)
