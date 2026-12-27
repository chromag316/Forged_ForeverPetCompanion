local _, ns = ...

-- Reads the pet's numbers from the game, the way the pet page of Blizzard's
-- character window does.
--
-- The client can hand addons "secret" values that error when compared or
-- calculated with. Every reader here returns nil when it gets one, and the
-- window then keeps what it last showed.

local GREEN, RED = "|cff20ff20", "|cffff2020"

local function AnySecret(...)
    if not issecretvalue then return false end
    for i = 1, select("#", ...) do
        if issecretvalue((select(i, ...))) then return true end
    end
    return false
end

-- Green above the pet's base value, red below it, like the character window.
local function Colored(text, bonus)
    if bonus > 0 then return GREEN .. text .. "|r" end
    if bonus < 0 then return RED .. text .. "|r" end
    return text
end

local function Percent(value)
    return string.format("%.1f%%", value)
end

------------------------------------------------------------------------
-- Stats: each returns the value's text and its tooltip lines
-- ({ left, right } pairs), or nil when the game hides the numbers.
------------------------------------------------------------------------

local function Armor()
    local base, effective, _, bonus = UnitArmor("pet")
    local level = UnitEffectiveLevel("pet")
    if AnySecret(base, effective, bonus, level) then return nil end
    local reduction = C_PaperDollInfo.GetArmorEffectiveness(effective, level)
    if AnySecret(reduction) then return nil end
    return Colored(BreakUpLargeNumbers(effective), bonus), {
        { "Physical damage reduction", Percent(reduction * 100) },
        { "Against an attacker of level", tostring(level) },
    }
end

local function Damage()
    local low, high, _, _, plus, minus, percent = UnitDamage("pet")
    local speed = UnitAttackSpeed("pet")
    if AnySecret(low, high, plus, minus, percent, speed) then return nil end

    local bonus = 0
    if percent > 0 then
        local average = (low + high) / 2
        bonus = average - (average / percent - plus - minus)
        if math.abs(bonus) < 0.1 then bonus = 0 end   -- rounding
    end

    local shownLow = math.max(math.floor(low), 1)
    local shownHigh = math.max(math.ceil(high), 1)
    local text = BreakUpLargeNumbers(shownLow) .. " - " .. BreakUpLargeNumbers(shownHigh)
    local lines = {}
    if speed > 0 then
        lines[1] = { "Attack speed", string.format("%.2f", speed) }
        lines[2] = { "Damage per second", string.format("%.1f", (shownLow + shownHigh) / 2 / speed) }
    end
    return Colored(text, bonus), lines
end

local function AttackPower()
    local base, plus, minus = UnitAttackPower("pet")
    if AnySecret(base, plus, minus) then return nil end
    local bonus = plus + minus
    local lines = { { "Base", BreakUpLargeNumbers(base) } }
    if plus ~= 0 then lines[#lines + 1] = { "Bonus", GREEN .. "+" .. BreakUpLargeNumbers(plus) .. "|r" } end
    if minus ~= 0 then lines[#lines + 1] = { "Penalty", RED .. BreakUpLargeNumbers(minus) .. "|r" } end
    return Colored(BreakUpLargeNumbers(math.max(base + bonus, 0)), bonus), lines
end

-- Critical strike and haste show the higher of melee and spell, as the
-- character window does.
local function MeleeAndSpell(melee, spell)
    if AnySecret(melee, spell) then return nil end
    return Percent(math.max(melee, spell)), {
        { "Melee", Percent(melee) },
        { "Spell", Percent(spell) },
    }
end

local function Crit()
    return MeleeAndSpell(GetPetCritChance())
end

local function Haste()
    return MeleeAndSpell(GetPetMeleeHaste(), UnitSpellHaste("pet"))
end

-- In the order the window lists them. Labels are the game's own, in the
-- client's language.
ns.STATS = {
    { label = STAT_ARMOR, read = Armor },
    { label = DAMAGE, read = Damage },
    { label = STAT_ATTACK_POWER, read = AttackPower },
    { label = STAT_CRITICAL_STRIKE, read = Crit },
    { label = STAT_HASTE, read = Haste },
}

------------------------------------------------------------------------
-- The pet itself
------------------------------------------------------------------------

-- "Level 12 Cat (Fluffy)", the part in () in white. Without the name while it's just the family's.
function ns.PetTitle()
    local name = UnitName("pet")
    local family = UnitCreatureFamily("pet")
    local level = UnitLevel("pet")
    if AnySecret(name, family, level) then return nil end
    local title = UNIT_TYPE_LEVEL_TEMPLATE:format(level, family or "")
    if name and name ~= "" and name ~= UNKNOWNOBJECT and name ~= family then
        title = title .. " |cffffffff(" .. name .. ")|r"
    end
    return title
end

-- Only hunter pets have experience, loyalty and training points.
function ns.IsHunterPet()
    local _, isHunterPet = HasPetUI()
    return isHunterPet and true or false
end

function ns.Loyalty()
    local loyalty = C_PetInfo.GetPetLoyalty()
    if AnySecret(loyalty) then return nil end
    return loyalty or ""
end

-- Points left to spend; negative when the pet has spent more than it has.
function ns.TrainingPoints()
    local total, used = C_PetInfo.GetPetTrainingPoints()
    if AnySecret(total, used) then return nil end
    return total - used
end

-- Current and needed experience. Needed is 0 when the pet can't gain any:
-- it is at your level, or at the level cap.
function ns.Experience()
    local current, needed = GetPetExperience()
    local petLevel, playerLevel = UnitLevel("pet"), UnitLevel("player")
    if AnySecret(current, needed, petLevel, playerLevel) then return nil end
    if petLevel >= playerLevel then return 0, 0 end
    return current or 0, needed or 0
end
