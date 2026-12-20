
-- use_time: seconds it takes to use the medicine (scaled by the TreatmentTime config), 4 if not set
SH_KAHS_MEDICAMENTS = {
    -- pill form
    ibuprofen = {
        name = "Ibuprofen",
        items = {"ibuprofen"},
        use_time = 2
    },
    paracetamol = {
        name = "Paracetamol",
        items = {"paracetamol"},
        use_time = 2
    },
    amoxicillin = {
        name = "Amoxicillin",
        items = {"amoxicillin"},
        use_time = 2
    },
    haloperidol = {
        name = "Haloperidol",
        items = {"haloperidol"},
        use_time = 2
    },
    levetiracetam = {
        name = "Levetiracetam",
        items = {"levetiracetam"},
        use_time = 2
    },
    methadone = {
        name = "Methadone",
        items = {"methadone"},
        use_time = 2
    },
    alcohol = {
        name = "Alcohol",
        items = {"alcohol"}, -- needs to be more specific
        use_time = 2
    },
    morphine = {
        name = "Morphine",
        items = {"morphine"}, -- needs to be more specific
        use_time = 3,
        worsens = {"opiate_addiction", "opiate_withdrawal"}
    },

    -- others
    bandage = {
        name = "Bandage",
        items = {"bandage"},
        use_time = 4
    },
    splint = {
        name = "Splint",
        items = {"splint", "fracture_splint"},
        use_time = 6
    },
    bloodbag_replika = {
        name = "Bloodbag Replika",
        items = {"bloodbag_replika"},
        use_time = 8,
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
        use_time = 8,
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
        use_time = 8,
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
        items = {"medkit_big", "medkit_small"},
        use_time = 6
    },
    repair_patch = {
        name = "Repair Patch",
        items = {"repair_patch"},
        use_time = 3,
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
        use_time = 3,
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
- sleeping (lying down with /CharFallOver)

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

/*
Status fields:
- speed_mul: movement speed multiplier while you have the status (stacks, floored by the MinSpeed config)
- stamina_mul: stamina regen multiplier, drain gets divided by it
- no_sprint / no_jump: blocks sprinting / jumping
- aim_sway: how much your aim drifts while your weapon is raised
- icon: icon from materials/kahs/
- effects: screen effects while you have it, the strongest of each one is used
    desaturate (0-1), vignette (0-1, dark edges), pulse (0-1, red edges in a heartbeat),
    blur (0-1), sway (view drift in degrees), tint (Color) with tint_amount (0-1)
*/

KAHS_SERIOUS = 1
KAHS_SEMI_SERIOUS = 2
KAHS_MILD = 3

SH_KAHS_HEALTH_STATUSES = {
-- Main statuses gained from external sources
    bruises = {
        name = "Bruises",
        icon = "bruise",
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
        icon = "heart",
        speed_mul = 0.85,
        health_drop_by = 1,
        health_drop_delay = 9,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_BULLET,
        stamina_mul = 0.97,
        healed_by = {"medkit", "repair_spray"},
        effects = {pulse = 0.2},
        serious = KAHS_SERIOUS
    },

    slash_wounds = {
        name = "Slash Wounds",
        icon = "slash",
        speed_mul = 0.92,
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
        icon = "slash",
        speed_mul = 0.95,
        health_drop_by = 1,
        health_drop_delay = 11,
        can_get_infected = false,
        bleeds = true,
        can_kill = true,
        dmg_type = DMG_SLASH,
        stamina_mul = 0.97,
        reduced_by = {"time", "sleeping"},
        healed_by = {"bandage", "morphine", "medkit", "repair_spray", "repair_patch"},
        natural_heal_time = 1600,
        serious = KAHS_SEMI_SERIOUS
    },

    internal_wounds = {
        name = "Internal Wounds",
        icon = "heart",
        speed_mul = 0.85,
        health_drop_by = 1,
        health_drop_delay = 7,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_CLUB,
        stamina_mul = 0.97,
        reduced_by = {"morphine"},
        healed_by = {"medkit"},
        effects = {pulse = 0.15},
        serious = KAHS_SERIOUS
    },

    gunshot_wounds = {
        name = "Gunshot Wounds",
        icon = "bullet",
        speed_mul = 0.8,
        health_drop_by = 1,
        health_drop_delay = 7,
        can_get_infected = true,
        bleeds = true,
        can_kill = true,
        dmg_type = DMG_BULLET,
        stamina_mul = 0.95,
        reduced_by = {"morphine"},
        healed_by = {"medkit", "repair_spray"},
        effects = {pulse = 0.25},
        serious = KAHS_SERIOUS
    },

    retained_bullet = {
        name = "Retained Bullet",
        icon = "bullet",
        speed_mul = 0.9,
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
        icon = "flame",
        speed_mul = 0.95,
        health_drop_by = 1,
        health_drop_delay = 18,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_BURN,
        reduced_by = {"time"},
        healed_by = {"bandage", "medkit", "repair_spray", "repair_patch"},
        natural_heal_time = 1200,
        effects = {pulse = 0.15},
        serious = KAHS_MILD
    },

    chemical_burns = {
        name = "Chemical burns",
        icon = "flame",
        speed_mul = 0.93,
        health_drop_by = 1,
        health_drop_delay = 15,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_BURN,
        reduced_by = {"time"},
        healed_by = {"bandage", "medkit", "repair_spray", "repair_patch"},
        natural_heal_time = 1600,
        effects = {pulse = 0.2},
        serious = KAHS_SEMI_SERIOUS
    },

    opiate_addiction = {
        name = "Opiate addiction",
        icon = "syringe",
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
        icon = "syringe",
        speed_mul = 0.6,
        no_sprint = true,
        health_drop_by = 1,
        health_drop_delay = 3,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_POISON,
        worsened_by = {"morphine"},
        reduced_by = {"methadone"},
        effects = {blur = 0.7, sway = 3, desaturate = 0.3, vignette = 0.4},
        serious = KAHS_SERIOUS
    },

    opiate_withdrawal = {
        name = "Opiate withdrawal",
        icon = "syringe",
        speed_mul = 0.85,
        health_drop_by = 1,
        health_drop_delay = 10,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_PARALYZE,
        stamina_mul = 0.95,
        aim_sway = 0.6,
        reduced_by = {"time", "sleeping"},
        healed_by = {"morphine"},
        natural_heal_time = 1200,
        effects = {sway = 0.8, desaturate = 0.15},
        serious = KAHS_SEMI_SERIOUS
    },

    -- legs and arms come from falls and hits to that hitgroup
    broken_leg = {
        name = "Broken Leg",
        icon = "bone",
        speed_mul = 0.55,
        no_sprint = true,
        no_jump = true,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_PARALYZE,
        stamina_mul = 0.9,
        reduced_by = {"medkit", "splint", "time", "sleeping"},
        natural_heal_time = 4000,
        serious = KAHS_SEMI_SERIOUS
    },

    broken_arm = {
        name = "Broken Arm",
        icon = "bone",
        aim_sway = 1.5,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.95,
        reduced_by = {"medkit", "splint", "time", "sleeping"},
        natural_heal_time = 3000,
        serious = KAHS_SEMI_SERIOUS
    },

    -- hits to the head
    concussion = {
        name = "Concussion",
        icon = "concussion",
        speed_mul = 0.9,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        aim_sway = 0.8,
        reduced_by = {"time", "sleeping", "paracetamol"},
        natural_heal_time = 600,
        effects = {blur = 0.5, sway = 1.5, vignette = 0.2},
        serious = KAHS_SEMI_SERIOUS
    },

-- Statuses gained by other active owned statuses
    psychosis = {
        name = "Psychosis",
        icon = "eye",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time", "alcohol", "sleeping"},
        healed_by = {"haloperidol"},
        natural_heal_time = 1000,
        effects = {tint = Color(140, 60, 200), tint_amount = 0.2, sway = 0.5},
        serious = KAHS_SERIOUS
    },

    -- always gets applied if any owned status has bleeds = true and isnt treated
    bloodloss = {
        name = "Bloodloss",
        icon = "bleeding",
        speed_mul = 0.85,
        health_drop_by = 1,
        health_drop_delay = 4,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_SLASH,
        reduced_by = {"time", "bloodbag"},
        healed_by = {"bandage", "medkit", "repair_spray", "repair_patch"},
        natural_heal_time = 1000,
        effects = {desaturate = 0.6, vignette = 0.4},
        serious = KAHS_SERIOUS
    },

    -- chance to appear when any owned status has can_get_infected
    infection = {
        name = "Infection",
        icon = "infected",
        speed_mul = 0.9,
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
        effects = {tint = Color(170, 200, 60), tint_amount = 0.12, sway = 0.3},
        serious = KAHS_SEMI_SERIOUS
    },

    -- appears when oxygen generators fail
    oxygen_low = {
        name = "Oxygen Low",
        icon = "lungs",
        speed_mul = 0.7,
        no_sprint = true,
        health_drop_by = 1,
        health_drop_delay = 1.5,
        can_get_infected = false,
        bleeds = false,
        dmg_type = DMG_DROWN,
        can_kill = true,
        effects = {vignette = 0.9, desaturate = 0.4, blur = 0.3},
        serious = KAHS_SERIOUS
    },

    paralysis = {
        name = "Paralysis",
        icon = "bolt",
        speed_mul = 0.3,
        no_sprint = true,
        no_jump = true,
        health_drop_by = 1,
        health_drop_delay = 17,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.4,
        reduced_by = {"time", "levetiracetam"},
        natural_heal_time = 1200,
        effects = {vignette = 0.4},
        serious = KAHS_SEMI_SERIOUS
    },

    nerve_damage = {
        name = "Nerve Damage",
        icon = "bolt",
        speed_mul = 0.6,
        health_drop_by = 1,
        health_drop_delay = 12,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.5,
        aim_sway = 1,
        effects = {sway = 1},
        serious = KAHS_SEMI_SERIOUS
    },

    radiation = {
        name = "Radiation",
        icon = "radiation",
        speed_mul = 0.95,
        health_drop_by = 1,
        health_drop_delay = 10,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time"},
        natural_heal_time = 3000,
        effects = {tint = Color(90, 255, 90), tint_amount = 0.15},
        serious = KAHS_SEMI_SERIOUS
    },


-- HARMLESS STATUSES
    shock = {
        name = "Shock",
        icon = "warning",
        speed_mul = 0.95,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.9,
        reduced_by = {"time", "sleeping"},
        healed_by = {"alcohol"},
        natural_heal_time = 600,
        effects = {blur = 0.15, desaturate = 0.15},
        serious = KAHS_MILD
    },

    pain = {
        name = "Pain",
        icon = "pain",
        speed_mul = 0.95,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.9,
        reduced_by = {"time", "sleeping"},
        healed_by = {"ibuprofen", "paracetamol", "medkit", "repair_spray", "repair_patch", "alcohol"},
        natural_heal_time = 600,
        effects = {pulse = 0.2},
        serious = KAHS_MILD
    },


-- SELF RP STATUSES
    depression = {
        name = "Depression",
        icon = "mood",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time", "sleeping"},
        healed_by = {"alcohol"},
        natural_heal_time = 2000,
        effects = {desaturate = 0.3},
        serious = KAHS_MILD
    },

    sadness = {
        name = "Sadness",
        icon = "mood",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time", "sleeping"},
        healed_by = {"alcohol"},
        natural_heal_time = 2000,
        effects = {desaturate = 0.2},
        serious = KAHS_MILD
    },
}
