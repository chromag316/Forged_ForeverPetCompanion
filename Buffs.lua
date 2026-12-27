local _, ns = ...

-- The pet's buffs, and its debuffs on the next row, below the game's pet frame.
--
-- The icons are drawn by Blizzard's aura container: the addon only says where
-- they go and what they look like, so they keep working in combat, when the
-- game hides aura details from addons. It handles their tooltips too.

local SIZE = 22
local SPACING = 2
local PER_ROW = 5       -- as wide as the pet frame
local MAX_ICONS = 15    -- of each

-- Right below the pet frame, from the portrait's left edge.
local LEFT, TOP = 5, -50

local function SetUpIcon(button)
    button:SetSize(SIZE, SIZE)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)   -- without the icon's own border
    button:SetIcon(icon)

    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints()
    cooldown:SetReverse(true)
    cooldown:SetDrawEdge(false)
    cooldown:SetHideCountdownNumbers(true)   -- the text below replaces them
    button:SetDurationCooldown(cooldown)

    -- Above the cooldown's shade.
    local overlay = CreateFrame("Frame", nil, button)
    overlay:SetAllPoints()
    overlay:SetFrameLevel(cooldown:GetFrameLevel() + 1)

    local duration = overlay:CreateFontString(nil, "OVERLAY", "SystemFont_Outline_Small")
    duration:SetPoint("TOP", 0, -1)
    button:SetDurationText(duration)

    local count = overlay:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    count:SetPoint("BOTTOMRIGHT", 1, 0)
    button:SetApplicationCount(count)
    return overlay
end

-- Debuffs get the target frame's border, in the color of their type (magic,
-- poison...), or red without one.
local function SetUpDebuffIcon(button)
    local overlay = SetUpIcon(button)
    local border = overlay:CreateTexture(nil, "ARTWORK")
    border:SetTexture("Interface\\Buttons\\UI-Debuff-Overlays")
    border:SetTexCoord(0.296875, 0.5703125, 0, 0.515625)
    border:SetPoint("TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", 1, -1)
    button:AddDispelTypeTexture(border, {
        style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
        showWithoutDispelType = true,
    })
end

local container

local function AddGroup(name, filter, setUp)
    container:AddAuraGroup(name, filter, {
        maxFrameCount = MAX_ICONS,
        initializeFrame = setUp,
        layout = {
            elementSpacing = SPACING, lineSpacing = SPACING, groupLineSpacing = SPACING,
            elementWidth = SIZE, elementHeight = SIZE,
            forceNewLine = true,   -- a group without icons takes no row
        },
    })
end

function ns.CreateBuffs()
    -- A child of the pet frame, so it shows, moves and scales with it.
    container = CreateFrame("AuraContainer", nil, PetFrame, "CustomAuraContainerTemplate")
    container:SetPoint("TOPLEFT", PetFrame, "TOPLEFT", LEFT, TOP)
    container:SetFlowLayoutMaximumLineSize(PER_ROW * SIZE + (PER_ROW - 1) * SPACING)
    container:SetUnit("pet")
    AddGroup("Buffs", "HELPFUL", SetUpIcon)
    AddGroup("Debuffs", "HARMFUL", SetUpDebuffIcon)

    -- The pet frame's own debuff icons: a filtered selection, in the same
    -- place. Ours show them all.
    PetFrame.AuraFrameContainer:Hide()
end

-- Another pet is still the unit "pet", so the container has to be told.
function ns.RefreshBuffs()
    if container then container:UpdateAllAuras() end
end
