local _, ns = ...

-- The pet's debuffs above the game's pet frame, and its buffs below it. They run
-- from right to left, in the size of the target frame's icons. The rest is like the
-- player's own: the time left above debuffs and below buffs, and a border around
-- debuffs with a symbol for their type.
--
-- The icons are drawn by Blizzard's aura container: the addon only says where
-- they go and what they look like, so they keep working in combat, when the
-- game hides aura details from addons. It handles their tooltips too.

-- The target frame's, for the player's own buffs and debuffs.
local SIZE = 21
local SPACING = 3       -- between icons, and between rows
local TIME_HEIGHT = 11  -- the time left, outside the icon
local BORDER = SIZE * 40 / 30   -- the player's: 40 around an icon of 30

local PER_ROW = 5       -- about as wide as the pet frame
local MAX_ICONS = 15    -- of each

-- From the pet frame's top right corner: where the rows end on the right, the
-- bottom of the debuffs and the top of the buffs.
local RIGHT, DEBUFFS_BOTTOM, BUFFS_TOP = -3, 10, -50

-- The icon is at one end of the button, the time at the other.
local function SetUpIcon(button, iconEnd, timeEnd)
    button:SetSize(SIZE, SIZE + TIME_HEIGHT)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint(iconEnd)
    icon:SetSize(SIZE, SIZE)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)   -- without the icon's own border
    button:SetIcon(icon)

    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints(icon)
    cooldown:SetReverse(true)
    cooldown:SetDrawEdge(false)
    cooldown:SetHideCountdownNumbers(true)   -- the text below replaces them
    button:SetDurationCooldown(cooldown)

    -- Above the cooldown's shade.
    local overlay = CreateFrame("Frame", nil, button)
    overlay:SetAllPoints(icon)
    overlay:SetFrameLevel(cooldown:GetFrameLevel() + 1)

    local duration = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    duration:SetPoint(iconEnd, icon, timeEnd)
    button:SetDurationText(duration)

    local count = overlay:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    count:SetPoint("BOTTOMRIGHT", 1, 0)
    button:SetApplicationCount(count)
    return overlay
end

local function SetUpBuff(button)
    SetUpIcon(button, "TOP", "BOTTOM")
end

local function SetUpDebuff(button)
    local overlay = SetUpIcon(button, "BOTTOM", "TOP")
    local border = overlay:CreateTexture(nil, "ARTWORK")
    border:SetPoint("CENTER")
    border:SetSize(BORDER, BORDER)
    button:AddDispelTypeTexture(border, {
        style = Enum.CustomAuraButtonDispelTypeTextureStyle.BorderWithIcon,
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
            elementWidth = SIZE, elementHeight = SIZE + TIME_HEIGHT,
        },
    })
    table.insert(containers, container)
end

function ns.CreateBuffs()
    CreateBlock("Debuffs", "HARMFUL", SetUpDebuff, "BOTTOMRIGHT", DEBUFFS_BOTTOM, AnchorUtil.FlowDirection.Up)
    CreateBlock("Buffs", "HELPFUL", SetUpBuff, "TOPRIGHT", BUFFS_TOP, AnchorUtil.FlowDirection.Down)

    -- The pet frame's own debuff icons: a filtered selection of ours, and in
    -- the way of the buffs.
    PetFrame.AuraFrameContainer:Hide()
end

-- Another pet is still the unit "pet", so the containers have to be told.
function ns.RefreshBuffs()
    for _, container in ipairs(containers) do container:UpdateAllAuras() end
end
