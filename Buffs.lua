local _, ns = ...

-- The pet's buffs, in a row below the game's pet frame.
--
-- The icons are drawn by Blizzard's aura container: the addon only says where
-- they go and what they look like, so they keep working in combat, when the
-- game hides aura details from addons. It handles their tooltips too.

local SIZE = 22
local SPACING = 2
local PER_ROW = 5       -- as wide as the pet frame
local MAX_BUFFS = 15

-- Lines up with the portrait's left edge, below the line right of the
-- portrait where the pet frame shows the pet's debuffs.
local LEFT, TOP = 5, -60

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
end

local container

function ns.CreateBuffs()
    -- A child of the pet frame, so it shows, moves and scales with it.
    container = CreateFrame("AuraContainer", nil, PetFrame, "CustomAuraContainerTemplate")
    container:SetPoint("TOPLEFT", PetFrame, "TOPLEFT", LEFT, TOP)
    container:SetFlowLayoutMaximumLineSize(PER_ROW * SIZE + (PER_ROW - 1) * SPACING)
    container:SetUnit("pet")
    container:AddAuraGroup("Buffs", "HELPFUL", {
        maxFrameCount = MAX_BUFFS,
        initializeFrame = SetUpIcon,
        layout = {
            elementSpacing = SPACING, lineSpacing = SPACING,
            elementWidth = SIZE, elementHeight = SIZE,
        },
    })
end

-- Another pet is still the unit "pet", so the container has to be told.
function ns.RefreshBuffs()
    if container then container:UpdateAllAuras() end
end
