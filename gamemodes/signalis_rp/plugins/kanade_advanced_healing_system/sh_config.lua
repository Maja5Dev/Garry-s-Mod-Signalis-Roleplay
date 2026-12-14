
SH_KAHS_MEDICAMENTS = {
    -- pill form
    ibuprofen = {
        name = "Ibuprofen",
        items = {"ibuprofen"}
    },
    paracetamol = {
        name = "Paracetamol",
        items = {"paracetamol"}
    },
    amoxicillin = {
        name = "Amoxicillin",
        items = {"amoxicillin"}
    },
    haloperidol = {
        name = "Haloperidol",
        items = {"haloperidol"}
    },
    levetiracetam = {
        name = "Levetiracetam",
        items = {"levetiracetam"}
    },
    methadone = {
        name = "Methadone",
        items = {"methadone"}
    },
    alcohol = {
        name = "Alcohol",
        items = {"alcohol"} -- needs to be more specific
    },
    morphine = {
        name = "Morphine",
        items = {"morphine"}, -- needs to be more specific
        worsens = {"opiate_addiction", "opiate_withdrawal"}
    },

    -- others
    bandage = {
        name = "Bandage",
        items = {"bandage"}
    },
    splint = {
        name = "Splint",
        items = {"splint", "fracture_splint"}
    },
    bloodbag_replika = {
        name = "Bloodbag Replika",
        items = {"bloodbag_replika"},
        replika_only = true,
        gestalt_on_use = function(ply, statusName, itemName)
            ply:GiveHealthStatus("chemical_burns")
            ply:GiveHealthStatus("organ_damage")
            ply:GiveHealthStatus("shock", 500)
            ply:GiveHealthStatus("pain", 500)
            return 2
        end
    },
    bloodbag = {
        name = "Gestalt Bloodbag",
        items = {"bloodbag"},
        replika_can_use = false,
        replika_on_use = function(ply, statusName, itemName)
            ply:GiveHealthStatus("paralysis")
            ply:GiveHealthStatus("shock", 1000)
            ply:GiveHealthStatus("pain", 1000)
            return 2
        end
    },
    ivbag = {
        name = "IV bag",
        items = {"ivbag"},
        replika_can_use = false,
        replika_on_use = function(ply, statusName, itemName)
            ply:GiveHealthStatus("paralysis")
            ply:GiveHealthStatus("shock", 1000)
            ply:GiveHealthStatus("pain", 1000)
            return 2
        end
    },
    medkit = {
        name = "Medkit",
        items = {"medkit_big", "medkit_small"}
    },
    repair_patch = {
        name = "Repair Patch",
        items = {"repair_patch"},
        replika_only = true,
        gestalt_on_use = function(ply, statusName, itemName)
            ply:GiveHealthStatus("chemical_burns")
            ply:GiveHealthStatus("shock", 500)
            ply:GiveHealthStatus("pain", 500)
            return 2
        end
    },
    repair_spray = {
        name = "Repair Spray",
        items = {"repair_spray", "repair_spray_big"},
        replika_only = true,
        gestalt_on_use = function(ply, statusName, itemName)
            ply:GiveHealthStatus("chemical_burns")
            ply:GiveHealthStatus("shock", 500)
            ply:GiveHealthStatus("pain", 500)
            return 2
        end
    },
}

/*
Medication types:
- time
- sleeping

- ibuprofen
- paracetamol
- bandage
- medkit
- repair_spray
- amoxicillin

- morphine
- methadone
- alcohol

- haloperidol
- levetiracetam
*/

KAHS_SERIOUS = 1
KAHS_SEMI_SERIOUS = 2
KAHS_MILD = 3

SH_KAHS_HEALTH_STATUSES = {
-- Main statuses gained from external sources
    bruises = {
        name = "Bruises",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.97,
        reduced_by = {"time", "sleeping"},
        healed_by = {"bandage", "morphine", "medkit", "repair_spray", "repair_patch"},
        natural_heal_time = 900,
        serious = false
    },

    organ_damage = {
        name = "Organ Damage",
        health_drop_by = 1,
        health_drop_delay = 9,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_BULLET,
        stamina_mul = 0.97,
        healed_by = {"medkit", "repair_spray"},
        serious = KAHS_SERIOUS
    },

    slash_wounds = {
        name = "Slash Wounds",
        health_drop_by = 1,
        health_drop_delay = 9,
        can_get_infected = false,
        bleeds = true,
        can_kill = true,
        dmg_type = DMG_SLASH,
        stamina_mul = 0.97,
        reduced_by = {"bandage", "morphine"},
        healed_by = {"medkit", "repair_spray", "repair_patch"},
        serious = KAHS_SEMI_SERIOUS
    },

    lacerations = {
        name = "Lacerations",
        health_drop_by = 1,
        health_drop_delay = 11,
        can_get_infected = false,
        bleeds = true,
        can_kill = true,
        dmg_type = DMG_SLASH,
        stamina_mul = 0.97,
        reduced_by = {"time"},
        healed_by = {"bandage", "morphine", "medkit", "repair_spray", "repair_patch"},
        natural_heal_time = 1600,
        serious = KAHS_SEMI_SERIOUS
    },

    internal_wounds = {
        name = "Internal Wounds",
        health_drop_by = 1,
        health_drop_delay = 7,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_CLUB,
        stamina_mul = 0.97,
        reduced_by = {"morphine"},
        healed_by = {"medkit"},
        serious = KAHS_SERIOUS
    },

    gunshot_wounds = {
        name = "Gunshot Wounds",
        health_drop_by = 1,
        health_drop_delay = 7,
        can_get_infected = true,
        bleeds = true,
        can_kill = true,
        dmg_type = DMG_BULLET,
        stamina_mul = 0.95,
        reduced_by = {"morphine"},
        healed_by = {"medkit", "repair_spray"},
        serious = KAHS_SERIOUS
    },

    retained_bullet = {
        name = "Retained Bullet",
        health_drop_by = 1,
        health_drop_delay = 5,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_BULLET,
        stamina_mul = 0.95,
        reduced_by = {"morphine"},
        healed_by = {"medkit"},
        serious = KAHS_SERIOUS
    },

    burn = {
        name = "Burn",
        health_drop_by = 1,
        health_drop_delay = 18,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_BURN,
        reduced_by = {"time"},
        healed_by = {"bandage", "medkit", "repair_spray", "repair_patch"},
        natural_heal_time = 1200,
        serious = KAHS_MILD
    },

    chemical_burns = {
        name = "Chemical burns",
        health_drop_by = 1,
        health_drop_delay = 15,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_BURN,
        reduced_by = {"time"},
        healed_by = {"bandage", "medkit", "repair_spray", "repair_patch"},
        natural_heal_time = 1600,
        serious = KAHS_SEMI_SERIOUS
    },

    opiate_addiction = {
        name = "Opiate addiction",
        health_drop_by = 1,
        health_drop_delay = 30,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        worsened_by = {"morphine"},
        reduced_by = {"time", "methadone"},
        develops_into = "opiate_overdose",
        natural_heal_time = 2000,
        serious = KAHS_SEMI_SERIOUS
    },

    opiate_overdose = {
        name = "Opiate overdose",
        health_drop_by = 1,
        health_drop_delay = 3,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_POISON,
        worsened_by = {"morphine"},
        reduced_by = {"methadone"},
        serious = KAHS_SERIOUS
    },

    opiate_withdrawal = {
        name = "Opiate withdrawal",
        health_drop_by = 1,
        health_drop_delay = 10,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_PARALYZE,
        stamina_mul = 0.95,
        reduced_by = {"time"},
        healed_by = {"morphine"},
        natural_heal_time = 1200,
        serious = KAHS_SEMI_SERIOUS
    },

    broken_limb = {
        name = "Broken Limb",
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_PARALYZE,
        stamina_mul = 0.9,
        reduced_by = {"medkits", "splint", "time"},
        natural_heal_time = 4000,
        serious = KAHS_SEMI_SERIOUS
    },

-- Statuses gained by other active owned statuses
    psychosis = {
        name = "Psychosis",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time", "alcohol"},
        healed_by = {"haloperidol"},
        natural_heal_time = 1000,
        serious = KAHS_SERIOUS
    },

    -- always gets applied if any owned status has bleeds = true and isnt treated
    bloodloss = {
        name = "Bloodloss",
        health_drop_by = 1,
        health_drop_delay = 4,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_SLASH,
        reduced_by = {"time", "bloodbag"},
        healed_by = {"bandage", "medkit", "repair_spray", "repair_patch"},
        natural_heal_time = 1000,
        serious = KAHS_SERIOUS
    },

    -- chance to appear when any owned status has can_get_infected
    infection = {
        name = "Infection",
        health_drop_by = 1,
        health_drop_delay = 10,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_POISON,
        stamina_mul = 0.9,
        reduced_by = {"time", "alcohol"},
        healed_by = {"amoxicillin"},
        natural_heal_time = 1800,
        serious = KAHS_SEMI_SERIOUS
    },

    -- appears when oxygen generators fail
    oxygen_low = {
        name = "Oxygen Low",
        health_drop_by = 1,
        health_drop_delay = 1.5,
        can_get_infected = false,
        bleeds = false,
        dmg_type = DMG_DROWN,
        can_kill = true,
        serious = KAHS_SERIOUS
    },

    paralysis = {
        name = "Paralysis",
        health_drop_by = 1,
        health_drop_delay = 17,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.4,
        reduced_by = {"time", "levetiracetam"},
        natural_heal_time = 1200,
        serious = KAHS_SEMI_SERIOUS
    },

    nerve_damage = {
        name = "Nerve Damage",
        health_drop_by = 1,
        health_drop_delay = 12,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.5,
        serious = KAHS_SEMI_SERIOUS
    },

    radiation = {
        name = "Radiation",
        health_drop_by = 1,
        health_drop_delay = 10,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time"},
        natural_heal_time = 3000,
        serious = KAHS_SEMI_SERIOUS
    },


-- HARMLESS STATUSES
    shock = {
        name = "Shock",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.9,
        reduced_by = {"time"},
        healed_by = {"alcohol"},
        natural_heal_time = 600,
        serious = KAHS_MILD
    },

    pain = {
        name = "Pain",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.9,
        reduced_by = {"time"},
        healed_by = {"ibuprofen", "paracetamol", "medkit", "repair_spray", "repair_patch", "alcohol"},
        natural_heal_time = 600,
        serious = KAHS_MILD
    },


-- SELF RP STATUSES
    depression = {
        name = "Depression",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time"},
        healed_by = {"alcohol"},
        natural_heal_time = 2000,
        serious = KAHS_MILD
    },

    sadness = {
        name = "Sadness",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time"},
        healed_by = {"alcohol"},
        natural_heal_time = 2000,
        serious = KAHS_MILD
    },
}
