local _, ns = ...

-- The pet's debuffs above the game's pet frame, and its buffs below it. They run
-- from right to left, with the size and spacing of the target frame's icons, the
-- time left on each icon, and a colored border around debuffs.
--
-- The icons are drawn by Blizzard's aura container: the addon only says where
-- they go and what they look like, so they keep working in combat, when the
-- game hides aura details from addons. It handles their tooltips too.

-- The target frame's, for the player's own buffs and debuffs.
local SIZE = 21
local SPACING = 3       -- between icons, and between rows

local PER_ROW = 5       -- about as wide as the pet frame
local MAX_ICONS = 15    -- of each

-- From the pet frame's top right corner: where the rows end on the right, the
-- bottom of the debuffs and the top of the buffs.
local RIGHT, DEBUFFS_BOTTOM, BUFFS_TOP = -3, 0, -50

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

-- Debuffs get a border, in the color of their type (magic,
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

local containers = {}

-- One block of icons, starting in its given corner. More rows go away from the
-- pet frame. A child of the pet frame, so it shows, moves and scales with it.
local function CreateBlock(name, filter, setUp, corner, y, rowDirection)
    local container = CreateFrame("AuraContainer", nil, PetFrame, "CustomAuraContainerTemplate")
    container:SetPoint(corner, PetFrame, "TOPRIGHT", RIGHT, y)
    container:SetFlowLayoutAnchorPoint(corner)
    container:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Left, rowDirection)
    container:SetFlowLayoutMaximumLineSize(PER_ROW * SIZE + (PER_ROW - 1) * SPACING)
    container:SetUnit("pet")
    container:AddAuraGroup(name, filter, {
        maxFrameCount = MAX_ICONS,
        initializeFrame = setUp,
        layout = {
            elementSpacing = SPACING, lineSpacing = SPACING,
            elementWidth = SIZE, elementHeight = SIZE,
        },
    })
    table.insert(containers, container)
end

function ns.CreateBuffs()
    CreateBlock("Debuffs", "HARMFUL", SetUpDebuffIcon, "BOTTOMRIGHT", DEBUFFS_BOTTOM, AnchorUtil.FlowDirection.Up)
    CreateBlock("Buffs", "HELPFUL", SetUpIcon, "TOPRIGHT", BUFFS_TOP, AnchorUtil.FlowDirection.Down)

    -- The pet frame's own debuff icons: a filtered selection of ours, and in
    -- the way of the buffs.
    PetFrame.AuraFrameContainer:Hide()
end

-- Another pet is still the unit "pet", so the containers have to be told.
function ns.RefreshBuffs()
    for _, container in ipairs(containers) do container:UpdateAllAuras() end
end
