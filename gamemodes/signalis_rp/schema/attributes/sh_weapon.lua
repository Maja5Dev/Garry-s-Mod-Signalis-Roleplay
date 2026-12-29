
ATTRIBUTE.name = "Weapon Knowledge"
ATTRIBUTE.description = "Your affinity for weapons."

ATTRIBUTE.minPossibleValue = 0
ATTRIBUTE.minValue = function(class)
    return class.min_weapon_knowledge
end

ATTRIBUTE.maxPossibleValue = 6
ATTRIBUTE.maxValue = function(class)
    return class.max_weapon_knowledge
end

ATTRIBUTE.defaultValue = function(class)
    return class.weapon_knowledge
end

ATTRIBUTE.noStartBonus = function(class)
    return class.weapon_noStartBonus
end

-- traits and items can push the level past the lowest or highest one
local function getLevel(character)
    return math.Clamp(math.Round(character:GetAttribute("weapon", 0)), 0, 6)
end

local spread_multipliers_for_level = {
    [0] = 1.8,
    [1] = 1.5,
    [2] = 1.3,
    [3] = 1.1,
    [4] = 1,
    [5] = 0.9,
    [6] = 0.85
}

ATTRIBUTE.CalculateSpread = function(character, spread)
    if !ix.config.Get("weaponProficiencySpread", true) then return spread end

    return spread * spread_multipliers_for_level[getLevel(character)]
end

local recoil_multipliers_for_level = {
    [0] = 2.5,
    [1] = 1.9,
    [2] = 1.5,
    [3] = 1.1,
    [4] = 1,
    [5] = 0.9,
    [6] = 0.85
}

ATTRIBUTE.CalculateRecoil = function(character, recoil)
    if !ix.config.Get("weaponProficiencyRecoil", true) then return recoil end

    return recoil * recoil_multipliers_for_level[getLevel(character)]
end

local anim_time_multipliers_for_level = {
    [0] = 1.2,
    [1] = 1.15,
    [2] = 1.1,
    [3] = 1.05,
    [4] = 1,
    [5] = 0.95,
    [6] = 0.9
}

ATTRIBUTE.CalculateAnimTime = function(character, animation, time)
    if !ix.config.Get("weaponProficiencyAnimations", true) then return time end

    if string.find(animation, "idle") || string.find(animation, "fire") || string.find(animation, "ready") then return time end

    return time * anim_time_multipliers_for_level[getLevel(character)]
end

-- lua_run print(Entity(1):GetCharacter():GetAttribute("weapon", 0))
-- lua_run print(Entity(1):GetCharacter():SetAttrib("weapon", 0))
