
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
    ssri = {
        name = "SSRI",
        -- also gives sanity back, see ITEM.addSanity
        items = {"ssri_pills"},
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
        -- drinking any item with ITEM.alcoholic = true counts, see the drinkable item base
        items = {},
        use_time = 2
    },
    morphine = {
        name = "Morphine",
        items = {"morphine"}, -- needs to be more specific
        use_time = 3,
        worsens = {"opiate_addiction", "opiate_withdrawal"}
    },
    aspirin = {
        name = "Aspirin",
        items = {"aspirin"},
        use_time = 2
    },
    analgesics = {
        name = "Amalgetics",
        items = {"amalgetics", "painkillers"},
        use_time = 2
    },
    cough_syrup = {
        name = "Cough syrup",
        items = {"cough_syrup"},
        use_time = 2
    },
    sedative = {
        name = "Sedative",
        items = {"sedative", "alprazolam"},
        use_time = 2,
        gives = {"sedated"}
    },
    adrenaline = {
        name = "Adrenaline",
        items = {"adrenaline"},
        use_time = 2,
        revives = true,
        gives = {"adrenaline_rush"}
    },
    stimulant = {
        name = "Stimulant",
        items = {"stim_replika", "stim_gestalt", "stim_army"},
        use_time = 2,
        gives = {"adrenaline_rush"}
    },
    heroin = {
        name = "Heroin",
        items = {"syringe_heroin"},
        use_time = 3,
        gives = {"opiate_high"},
        worsens = {"opiate_addiction", "opiate_withdrawal"}
    },

    -- substances, also what ITEM.substance on food refers to
    stimulating_solution = {
        name = "Stimulating solution",
        items = {"stimulating_solution"},
        use_time = 2,
        gives = {"stimulant_rush"},
        replika_can_use = false,
        replika_on_use = function(ply, statusName, itemName)
            ply:GiveHealthStatus("shock", 300)
            ply:GiveHealthStatus("pain", 300)
            return 2
        end
    },
    resonance_drops = {
        name = "Resonance drops",
        items = {"resonance_drops"},
        use_time = 2,
        gives = {"resonance_calm"}
    },
    expired_meds = {
        name = "Expired medicine",
        items = {"expired_meds"},
        use_time = 2,
        gives_random = {"sedated", "adrenaline_rush", "opiate_high", "food_poisoning", "mushroom_trip"}
    },
    leng_mushroom = {
        name = "Leng mushroom",
        items = {},
        gives = {"mushroom_trip"}
    },
    fly_agaric = {
        name = "Fly agaric",
        items = {},
        gives = {"mushroom_trip", "food_poisoning"}
    },
    spoiled_food = {
        name = "Spoiled food",
        items = {},
        gives = {"food_poisoning"}
    },
    methanol = {
        name = "Methanol",
        items = {},
        gives = {"methanol_poisoning"}
    },

    -- poisons, pour them into another bottle or swap the label to hide them
    rat_poison = {
        name = "Rat poison",
        items = {"rat_poison"},
        use_time = 2,
        gives = {"rat_poison_poisoning"}
    },
    cyanide = {
        name = "Cyanide",
        items = {"cyanide"},
        use_time = 2,
        gives = {"cyanide_poisoning"}
    },
    thallium = {
        name = "Thallium",
        items = {"thallium"},
        use_time = 2,
        gives = {"thallium_poisoning"}
    },
    arsenic = {
        name = "Arsenic",
        items = {"arsenic"},
        use_time = 2,
        gives = {"arsenic_poisoning"}
    },
    strychnine = {
        name = "Strychnine",
        items = {"strychnine"},
        use_time = 2,
        gives = {"strychnine_poisoning"}
    },
    digitalis = {
        name = "Digitalis",
        items = {"digitalis"},
        use_time = 2,
        gives = {"digitalis_poisoning"}
    },

    -- others
    bandage = {
        name = "Bandage",
        items = {"bandage"},
        use_time = 4,
        revives = true
    },
    splint = {
        name = "Splint",
        items = {"splint", "fracture_splint"},
        use_time = 6
    },
    tourniquet = {
        name = "Tourniquet",
        items = {"tourniquet"},
        use_time = 4
    },
    hemostatic = {
        name = "Hemostatic",
        items = {"hemostatic"},
        use_time = 3
    },
    burn_ointment = {
        name = "Burn ointment",
        items = {"burn_ointment"},
        use_time = 4
    },
    naloxone = {
        name = "Naloxone",
        items = {"naloxone"},
        use_time = 3
    },
    surgical_kit = {
        name = "Surgical kit",
        items = {"surgical_kit"},
        use_time = 12,
        revives = true
    },
    suture_kit = {
        name = "Suture kit",
        items = {"suture_kit"},
        use_time = 10
    },
    tweezers = {
        name = "Tweezers",
        items = {"tweezers"},
        use_time = 8
    },
    nicotine = {
        name = "Cigarettes",
        -- smoking them does it, see the smoking plugin
        items = {}
    },
    defibrillator = {
        name = "Defibrillator",
        items = {"defibrillator"},
        use_time = 5,
        revives = true
    },
    bloodbag_replika = {
        name = "Bloodbag Replika",
        items = {"bloodbag_replika", "ivbag_replika_blood", "syringe_replika_blood"},
        use_time = 8,
        revives = true,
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
        items = {"bloodbag", "ivbag_blood", "syringe_blood"},
        use_time = 8,
        revives = true,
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
        items = {"ivbag", "ivbag_insulin"},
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
        use_time = 6,
        revives = true
    },
    repair_patch = {
        name = "Repair Patch",
        items = {"repair_patch"},
        use_time = 3,
        revives = true,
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
        revives = true,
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
- ssri
- levetiracetam

- aspirin
- analgesics
- cough_syrup
- sedative (also alprazolam)
- adrenaline
- stimulant
- heroin
- tourniquet / hemostatic
- burn_ointment
- naloxone
- surgical_kit
- suture_kit
- tweezers
- nicotine (only from smoking)
- defibrillator (only revives)
- bloodbag / bloodbag_replika / ivbag (also the IV bags and blood syringes)
*/

/*
Medicament fields:
- items: item uniqueIDs that count as this medicine
- use_time: see above
- worsens: statuses it gives, or makes worse if you already have them
- gives: statuses it always gives, it can be taken even with nothing to treat
- gives_random: like gives, but only one of them, picked at random
- replika_only / replika_can_use = false: wrong body, gestalt_on_use / replika_on_use runs instead
- revives: gets someone who is downed back on their feet
- max_treats: how many statuses one use heals or eases, most serious first (overrides the MaxTreatments config, 0 = all)
*/

/*
Every status gets its own on/off switch in the config menu (Advanced Healing System Statuses),
named from its key, so infection is "Allow Infection" and gunshot_wounds is "Allow Gunshot Wounds".
Turning one off stops anything from giving it and clears it from whoever has it.
*/

/*
Status fields:
- speed_mul: movement speed multiplier while you have the status, above 1 makes you faster (stacks, floored by the MinSpeed config)
- stamina_mul: stamina regen multiplier, drain gets divided by it, above 1 makes you last longer
- causes: {status = chance}, gives that status now and then while you have this one, 1 in chance every 0.1s
- needs_config: nobody can have it while this config is off, for statuses that belong to another system
- no_timer: another plugin gives and removes it, so resting doesn't start a countdown on it
- coughs: makes you cough every so often
- leaves: status it turns into when its time runs out, being treated early or dying skips it
- hallucinates: makes them see and hear things, 1 to 3 like the levels in cl_hallucinations.lua of the sanity plugin
- stimulates: medicine that gives it makes your heart race, another dose while you still have it knocks you out
- onset: seconds until the first symptoms when medicine gives it, nobody can tell before that without a diagnosis
- contagious: only shown in the help menu, sv_virus.lua does the spreading
- no_sprint / no_jump: blocks sprinting / jumping
- aim_sway: how much your aim drifts while your weapon is raised
- icon: icon from materials/kahs/
- category / description: where and how it shows in the help menu (Help -> Health)
- known: everyone knows it, it always shows by name
- symptom / symptom_description / symptom_icon: what people who don't know the status see instead
- diagnose_level: Medical Knowledge needed to know it from training, or to diagnose it (tools add to your knowledge),
    people below it only learn it by being diagnosed with it
- progressive: has a level from 0 to 100 instead of a timer, other code moves it with KAHS_SetStatusLevel,
    its effects get stronger with the level. start_level is what it starts at when it's given like any other status,
    medicine_drop is how much a medicine from reduced_by takes off
- replika_only: Gestalts can't get it
- effects: screen effects while you have it, the strongest of each one is used
    desaturate (0-1), vignette (0-1, dark edges), pulse (0-1, red edges in a heartbeat),
    blur (0-1), sway (view drift in degrees), tint (Color) with tint_amount (0-1),
    frost (1 looks like /Cold, 2.5 is strong, drawn by maya_cold_status.lua), shiver (0-1, shaking in bursts),
    glow (Color) with glow_amount (0-1, coloured edges), breathe (0-1, dark edges that close in and open up again),
    drowsy (0-1, eyelids that keep falling, 1 closes them completely), warp (0-1, the view swims),
    specks (Color) with specks_amount (0-1, small spots that come and go)
*/

-- items that let you diagnose people, the number gets added to your Medical Knowledge for it
SH_KAHS_DIAGNOSTIC_TOOLS = {
    diagnostic_kit = 1,
    medkit_big = 0
}

-- order of the categories in the help menu, anything else goes after them
KAHS_CATEGORIES = {
    "kahsCategoryInjuries",
    "kahsCategoryComplications",
    "kahsCategorySubstances",
    "kahsCategoryEnvironment",
    "kahsCategoryMind"
}

KAHS_SERIOUS = 1
KAHS_SEMI_SERIOUS = 2
KAHS_MILD = 3

SH_KAHS_HEALTH_STATUSES = {
-- Main statuses gained from external sources
    bruises = {
        name = "Bruises",
        category = "kahsCategoryInjuries",
        description = "Discoloured, tender skin from blunt hits. Harmless and fades on its own.",
        symptom = "Tender Skin",
        symptom_description = "Sore, discoloured patches. Probably nothing serious.",
        symptom_icon = "bruise",
        diagnose_level = 1,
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
        category = "kahsCategoryInjuries",
        description = "Something inside is badly hurt. Slowly drains your health until properly treated.",
        symptom = "Deep Ache",
        symptom_description = "A heavy pain deep inside that won't go away.",
        symptom_icon = "pain",
        diagnose_level = 4,
        icon = "heart",
        speed_mul = 0.85,
        health_drop_by = 1,
        health_drop_delay = 9,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_BULLET,
        stamina_mul = 0.97,
        healed_by = {"medkit", "repair_spray", "surgical_kit"},
        effects = {pulse = 0.2},
        serious = KAHS_SERIOUS
    },

    slash_wounds = {
        name = "Slash Wounds",
        category = "kahsCategoryInjuries",
        description = "Deep cuts from a blade or claws. They bleed until bandaged.",
        symptom = "Bleeding Cut",
        symptom_description = "A deep cut that keeps bleeding.",
        symptom_icon = "slash",
        diagnose_level = 1,
        icon = "slash",
        speed_mul = 0.92,
        health_drop_by = 1,
        health_drop_delay = 9,
        can_get_infected = false,
        bleeds = true,
        can_kill = true,
        dmg_type = DMG_SLASH,
        stamina_mul = 0.97,
        reduced_by = {"bandage", "morphine", "tourniquet", "hemostatic"},
        healed_by = {"medkit", "repair_spray", "repair_patch", "surgical_kit", "suture_kit"},
        serious = KAHS_SEMI_SERIOUS
    },

    lacerations = {
        name = "Lacerations",
        category = "kahsCategoryInjuries",
        description = "Torn, ragged skin. Bleeds a little and closes up over time.",
        symptom = "Torn Skin",
        symptom_description = "Ragged, stinging scrapes.",
        symptom_icon = "slash",
        diagnose_level = 1,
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
        healed_by = {"bandage", "morphine", "medkit", "repair_spray", "repair_patch", "suture_kit"},
        natural_heal_time = 1600,
        serious = KAHS_SEMI_SERIOUS
    },

    internal_wounds = {
        name = "Internal Wounds",
        category = "kahsCategoryInjuries",
        description = "Internal bleeding from heavy blows or gunshots. Needs proper medical care.",
        symptom = "Sharp Inner Pain",
        symptom_description = "Something inside hurts with every breath and movement.",
        symptom_icon = "pain",
        diagnose_level = 3,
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
        healed_by = {"medkit", "surgical_kit"},
        effects = {pulse = 0.15},
        serious = KAHS_SERIOUS
    },

    gunshot_wounds = {
        name = "Gunshot Wounds",
        category = "kahsCategoryInjuries",
        description = "A bullet wound. Bleeds, hurts and can get infected if left untreated.",
        symptom = "Open Wound",
        symptom_description = "A bloody hole that throbs and burns.",
        symptom_icon = "injury",
        diagnose_level = 2,
        icon = "bullet",
        speed_mul = 0.8,
        health_drop_by = 1,
        health_drop_delay = 7,
        can_get_infected = true,
        bleeds = true,
        can_kill = true,
        dmg_type = DMG_BULLET,
        stamina_mul = 0.95,
        reduced_by = {"morphine", "tourniquet", "hemostatic", "suture_kit"},
        healed_by = {"medkit", "repair_spray", "surgical_kit"},
        effects = {pulse = 0.25},
        serious = KAHS_SERIOUS
    },

    retained_bullet = {
        name = "Retained Bullet",
        category = "kahsCategoryInjuries",
        description = "A bullet is still lodged inside you. It keeps hurting until it is removed.",
        symptom = "Stabbing Pain",
        symptom_description = "Something hard digs in from the inside when you move.",
        symptom_icon = "pain",
        diagnose_level = 3,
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
        healed_by = {"medkit", "surgical_kit", "tweezers"},
        serious = KAHS_SERIOUS
    },

    burn = {
        name = "Burn",
        category = "kahsCategoryInjuries",
        description = "Skin burned by fire or heat. Heals slowly on its own.",
        symptom = "Burning Skin",
        symptom_description = "Red, blistering skin that stings to the touch.",
        symptom_icon = "flame",
        diagnose_level = 1,
        icon = "flame",
        speed_mul = 0.95,
        health_drop_by = 1,
        health_drop_delay = 18,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_BURN,
        reduced_by = {"time"},
        healed_by = {"bandage", "medkit", "repair_spray", "repair_patch", "burn_ointment"},
        natural_heal_time = 1200,
        effects = {pulse = 0.15, glow = Color(255, 110, 30), glow_amount = 0.2},
        serious = KAHS_MILD
    },

    chemical_burns = {
        name = "Chemical burns",
        category = "kahsCategoryInjuries",
        description = "Skin eaten away by something corrosive.",
        symptom = "Raw Skin",
        symptom_description = "Skin that feels eaten away and won't stop stinging.",
        symptom_icon = "flame",
        diagnose_level = 2,
        icon = "flame",
        speed_mul = 0.93,
        health_drop_by = 1,
        health_drop_delay = 15,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_BURN,
        reduced_by = {"time"},
        healed_by = {"bandage", "medkit", "repair_spray", "repair_patch", "burn_ointment"},
        natural_heal_time = 1600,
        effects = {pulse = 0.2, glow = Color(190, 210, 50), glow_amount = 0.2},
        serious = KAHS_SEMI_SERIOUS
    },

    opiate_addiction = {
        name = "Opiate addiction",
        category = "kahsCategorySubstances",
        description = "Your body wants more opiates. More doses push you towards an overdose.",
        symptom = "Craving",
        symptom_description = "A gnawing want for something you can't quite name.",
        symptom_icon = "other",
        diagnose_level = 3,
        icon = "syringe",
        health_drop_by = 1,
        health_drop_delay = 30,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        worsened_by = {"morphine", "heroin"},
        reduced_by = {"time", "methadone"},
        develops_into = "opiate_overdose",
        natural_heal_time = 2000,
        serious = KAHS_SEMI_SERIOUS
    },

    opiate_overdose = {
        name = "Opiate overdose",
        category = "kahsCategorySubstances",
        description = "Too many opiates. Breathing slows and the world swims. Deadly if untreated.",
        symptom = "Slow Breathing",
        symptom_description = "Your breaths come slow and shallow, and the world swims.",
        symptom_icon = "lungs",
        diagnose_level = 3,
        icon = "syringe",
        speed_mul = 0.6,
        no_sprint = true,
        health_drop_by = 1,
        health_drop_delay = 3,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_POISON,
        worsened_by = {"morphine", "heroin"},
        reduced_by = {"methadone"},
        healed_by = {"naloxone"},
        effects = {blur = 0.7, sway = 3, desaturate = 0.3, vignette = 0.4, breathe = 0.6, drowsy = 0.9},
        serious = KAHS_SERIOUS
    },

    opiate_withdrawal = {
        name = "Opiate withdrawal",
        category = "kahsCategorySubstances",
        description = "Shaking, sweating and aching while your body goes without opiates.",
        symptom = "The Shakes",
        symptom_description = "Sweating, shaking and aching all over.",
        symptom_icon = "warning",
        diagnose_level = 3,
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
        reduced_by = {"time", "sleeping", "sedative"},
        healed_by = {"morphine", "heroin"},
        natural_heal_time = 1200,
        effects = {sway = 0.8, desaturate = 0.15, shiver = 0.6},
        serious = KAHS_SEMI_SERIOUS
    },

    -- both given and removed by the smoking plugin
    nicotine_addiction = {
        name = "Nicotine addiction",
        category = "kahsCategorySubstances",
        description = "Your body is used to cigarettes and wants another one before long. It only goes away if you stop smoking for hours.",
        symptom = "Restless Hands",
        symptom_description = "You keep reaching for something in your pocket.",
        symptom_icon = "other",
        diagnose_level = 1,
        icon = "lungs",
        no_timer = true,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.95,
        serious = KAHS_MILD
    },

    nicotine_withdrawal = {
        name = "Nicotine withdrawal",
        category = "kahsCategorySubstances",
        description = "Irritable, unfocused and shaky. A cigarette would fix it, for now.",
        symptom = "Irritability",
        symptom_description = "Everything gets on your nerves and your hands won't stay still.",
        symptom_icon = "mood",
        diagnose_level = 1,
        icon = "mood",
        progressive = true,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.85,
        aim_sway = 0.7,
        healed_by = {"nicotine"},
        effects = {shiver = 0.35, desaturate = 0.25},
        serious = KAHS_MILD
    },

    -- given by the medicine itself, see "gives" on the medicaments
    opiate_high = {
        name = "Opiate high",
        category = "kahsCategorySubstances",
        description = "A warm, heavy haze. Pain fades away, and so does your focus.",
        symptom = "Haze",
        symptom_description = "A warm, heavy haze over everything.",
        symptom_icon = "mood",
        diagnose_level = 2,
        icon = "syringe",
        speed_mul = 0.85,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        aim_sway = 0.8,
        reduced_by = {"time", "sleeping"},
        healed_by = {"naloxone"},
        natural_heal_time = 300,
        effects = {blur = 0.35, sway = 1.2, desaturate = 0.2, tint = Color(255, 200, 150), tint_amount = 0.1, glow = Color(255, 170, 90), glow_amount = 0.25, warp = 0.4, drowsy = 0.4},
        serious = KAHS_MILD
    },

    adrenaline_rush = {
        name = "Adrenaline rush",
        category = "kahsCategorySubstances",
        description = "Your heart pounds. You move faster and barely run out of breath, but your hands shake. Another dose on top of it knocks you out.",
        symptom = "Racing Heart",
        symptom_description = "Your heart pounds and your hands won't stay still.",
        symptom_icon = "heart",
        diagnose_level = 2,
        icon = "heart",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        speed_mul = 1.2,
        stamina_mul = 2.5,
        stimulates = true,
        aim_sway = 0.4,
        reduced_by = {"time", "sedative"},
        natural_heal_time = 90,
        effects = {pulse = 0.35, shiver = 0.2},
        serious = KAHS_MILD
    },

    sedated = {
        name = "Sedated",
        category = "kahsCategorySubstances",
        description = "Calm and drowsy. You move slowly and can't push yourself.",
        symptom = "Drowsiness",
        symptom_description = "Your body feels heavy and slow.",
        symptom_icon = "mood",
        diagnose_level = 1,
        icon = "mood",
        speed_mul = 0.85,
        no_sprint = true,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time", "sleeping", "adrenaline"},
        natural_heal_time = 240,
        effects = {blur = 0.2, vignette = 0.25, desaturate = 0.1, drowsy = 0.7},
        serious = KAHS_MILD
    },

    -- alcohol, given and moved by the provisions plugin
    drunk = {
        name = "Drunk",
        category = "kahsCategorySubstances",
        description = "The room moves when you do not. Worse the more you drink, and it passes with time.",
        known = true,
        icon = "mood",
        speed_mul = 0.85,
        aim_sway = 1.8,
        progressive = true,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        effects = {sway = 4, blur = 0.5, warp = 0.8, tint = Color(255, 210, 150), tint_amount = 0.1, drowsy = 0.5},
        serious = KAHS_MILD
    },

    hangover = {
        name = "Hangover",
        category = "kahsCategorySubstances",
        description = "Your head pounds and every light is too bright. Water and time help.",
        known = true,
        icon = "pain",
        speed_mul = 0.92,
        stamina_mul = 0.7,
        progressive = true,
        medicine_drop = 35,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"aspirin", "ibuprofen", "paracetamol", "analgesics"},
        effects = {pulse = 0.35, blur = 0.2, desaturate = 0.35, vignette = 0.3},
        serious = KAHS_MILD
    },

    alcohol_poisoning = {
        name = "Alcohol poisoning",
        category = "kahsCategorySubstances",
        description = "Far too much to drink. Breathing slows down and staying awake is a struggle.",
        symptom = "Stupor",
        symptom_description = "You can barely stay upright and everything is far away.",
        symptom_icon = "warning",
        diagnose_level = 1,
        icon = "warning",
        speed_mul = 0.6,
        no_sprint = true,
        health_drop_by = 1,
        health_drop_delay = 4,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_POISON,
        reduced_by = {"time"},
        healed_by = {"ivbag"},
        natural_heal_time = 480,
        effects = {blur = 0.7, sway = 4, vignette = 0.4, breathe = 0.5, drowsy = 0.85},
        serious = KAHS_SERIOUS
    },

    methanol_poisoning = {
        name = "Methanol poisoning",
        category = "kahsCategorySubstances",
        description = "That bottle was badly distilled. Your sight is going. Proper alcohol slows it down until a drip can clear it out.",
        symptom = "Failing Sight",
        symptom_description = "White spots eat into the edges of your vision.",
        symptom_icon = "warning",
        diagnose_level = 2,
        icon = "eye",
        onset = 120,
        speed_mul = 0.8,
        health_drop_by = 1,
        health_drop_delay = 4,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_POISON,
        reduced_by = {"time", "alcohol"},
        healed_by = {"ivbag"},
        natural_heal_time = 900,
        effects = {blur = 0.8, vignette = 0.6, desaturate = 0.5, specks = Color(240, 240, 240), specks_amount = 0.9},
        serious = KAHS_SERIOUS
    },

    alcohol_addiction = {
        name = "Alcohol dependence",
        category = "kahsCategorySubstances",
        description = "Your body is used to alcohol and wants more before long. It only goes away if you stop drinking for hours.",
        symptom = "Thirst",
        symptom_description = "Water does nothing for this thirst.",
        symptom_icon = "other",
        diagnose_level = 1,
        icon = "mood",
        no_timer = true,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.95,
        serious = KAHS_MILD
    },

    alcohol_withdrawal = {
        name = "Alcohol withdrawal",
        category = "kahsCategorySubstances",
        description = "Shaking hands and cold sweat. A drink would fix it, for now. Sedatives ease it.",
        symptom = "Cold Sweat",
        symptom_description = "Your hands shake and you sweat without being warm.",
        symptom_icon = "mood",
        diagnose_level = 1,
        icon = "warning",
        progressive = true,
        medicine_drop = 40,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.8,
        aim_sway = 1,
        reduced_by = {"sedative"},
        effects = {shiver = 0.6, desaturate = 0.25, sway = 0.5},
        serious = KAHS_SEMI_SERIOUS
    },

    -- given by the medicine or food itself, see "gives" on the medicaments
    food_poisoning = {
        name = "Food poisoning",
        category = "kahsCategorySubstances",
        description = "Something you ate disagrees with you. Badly.",
        symptom = "Nausea",
        symptom_description = "Your stomach cramps up and your mouth waters.",
        symptom_icon = "warning",
        diagnose_level = 1,
        icon = "warning",
        onset = 60,
        speed_mul = 0.85,
        stamina_mul = 0.7,
        health_drop_by = 1,
        health_drop_delay = 12,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        dmg_type = DMG_POISON,
        reduced_by = {"time", "sleeping"},
        healed_by = {"ivbag"},
        natural_heal_time = 480,
        effects = {tint = Color(170, 200, 60), tint_amount = 0.12, sway = 1, blur = 0.15},
        serious = KAHS_SEMI_SERIOUS
    },

    stimulant_rush = {
        name = "Wide awake",
        category = "kahsCategorySubstances",
        description = "No fatigue, no doubt. It feels like it could last forever, but it will not. Another dose on top of it knocks you out.",
        symptom = "Restless Energy",
        symptom_description = "You feel like you could work for days.",
        symptom_icon = "heart",
        diagnose_level = 2,
        icon = "heart",
        speed_mul = 1.1,
        stamina_mul = 1.8,
        stimulates = true,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time", "sedative"},
        leaves = "stimulant_crash",
        natural_heal_time = 480,
        effects = {pulse = 0.2, shiver = 0.1},
        serious = KAHS_MILD
    },

    stimulant_crash = {
        name = "Stimulant crash",
        category = "kahsCategorySubstances",
        description = "Everything the stimulant held back arrives at once. Only rest helps.",
        symptom = "Collapse",
        symptom_description = "All of your strength is gone at once.",
        symptom_icon = "mood",
        diagnose_level = 2,
        icon = "mood",
        speed_mul = 0.8,
        stamina_mul = 0.5,
        no_sprint = true,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time", "sleeping"},
        natural_heal_time = 600,
        effects = {desaturate = 0.4, vignette = 0.3, drowsy = 0.7, blur = 0.2},
        serious = KAHS_SEMI_SERIOUS
    },

    mushroom_trip = {
        name = "Hallucinating",
        category = "kahsCategorySubstances",
        description = "The mushrooms are working. Not everything you see and hear is there.",
        symptom = "Strange Colours",
        symptom_description = "The walls breathe and the colours have a sound.",
        symptom_icon = "eye",
        diagnose_level = 1,
        icon = "eye",
        hallucinates = 2,
        aim_sway = 1,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time", "sedative"},
        healed_by = {"haloperidol"},
        natural_heal_time = 420,
        effects = {warp = 1, sway = 1.5, tint = Color(90, 150, 255), tint_amount = 0.25, glow = Color(120, 80, 255), glow_amount = 0.4},
        serious = KAHS_MILD
    },

    resonance_calm = {
        name = "Attuned",
        category = "kahsCategorySubstances",
        description = "Perfect, quiet calm. Something is humming along with you.",
        symptom = "Calm",
        symptom_description = "You have not felt this peaceful in a long time.",
        symptom_icon = "mood",
        diagnose_level = 3,
        icon = "mood",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time"},
        leaves = "resonance_echo",
        natural_heal_time = 420,
        effects = {glow = Color(90, 210, 200), glow_amount = 0.25, warp = 0.2},
        serious = KAHS_MILD
    },

    resonance_echo = {
        name = "Echo of the Signal",
        category = "kahsCategorySubstances",
        description = "The calm is over and the Signal knows where you are. Antipsychotics shut it out.",
        symptom = "Voices",
        symptom_description = "Somebody is singing, very far away. It is getting closer.",
        symptom_icon = "warning",
        diagnose_level = 3,
        icon = "eye",
        hallucinates = 2,
        aim_sway = 0.6,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time", "sedative", "levetiracetam"},
        healed_by = {"haloperidol"},
        natural_heal_time = 600,
        effects = {tint = Color(200, 30, 30), tint_amount = 0.15, warp = 0.5, shiver = 0.3, specks = Color(200, 40, 40), specks_amount = 0.4},
        serious = KAHS_SEMI_SERIOUS
    },

    -- poisons, from the medicaments of the same name
    rat_poison_poisoning = {
        name = "Rat Poisoning",
        category = "kahsCategorySubstances",
        description = "Your blood no longer clots. You bruise at a touch and bleed on the inside.",
        symptom = "Easy Bruising",
        symptom_description = "Bruises you don't remember getting, and your gums are bleeding.",
        symptom_icon = "bruise",
        diagnose_level = 3,
        icon = "bleeding",
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_POISON,
        onset = 300,
        speed_mul = 0.9,
        health_drop_by = 1,
        health_drop_delay = 6,
        stamina_mul = 0.8,
        -- ~1min on average
        causes = {bloodloss = 600, bruises = 600},
        reduced_by = {"bloodbag", "bloodbag_replika"},
        healed_by = {"medkit"},
        natural_heal_time = 900,
        effects = {desaturate = 0.3, pulse = 0.15},
        serious = KAHS_SERIOUS
    },

    cyanide_poisoning = {
        name = "Cyanide Poisoning",
        category = "kahsCategorySubstances",
        description = "Your blood carries air your body can't use. It kills within minutes.",
        symptom = "Gasping",
        symptom_description = "You breathe and breathe and it does nothing.",
        symptom_icon = "lungs",
        diagnose_level = 3,
        icon = "lungs",
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_POISON,
        onset = 8,
        speed_mul = 0.6,
        no_sprint = true,
        health_drop_by = 1,
        health_drop_delay = 0.8,
        stamina_mul = 0.4,
        healed_by = {"medkit"},
        effects = {vignette = 0.5, pulse = 0.5, blur = 0.4, sway = 1.5, breathe = 0.8, specks = Color(225, 228, 220), specks_amount = 0.6},
        serious = KAHS_SERIOUS
    },

    thallium_poisoning = {
        name = "Thallium Poisoning",
        category = "kahsCategorySubstances",
        description = "A heavy metal that eats away at your nerves. Slow, and easily mistaken for something else.",
        symptom = "Tingling Limbs",
        symptom_description = "Your hands and feet burn and tingle, and your hair comes out in the comb.",
        symptom_icon = "bolt",
        diagnose_level = 4,
        icon = "bolt",
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_POISON,
        onset = 900,
        speed_mul = 0.8,
        health_drop_by = 1,
        health_drop_delay = 10,
        stamina_mul = 0.7,
        aim_sway = 0.8,
        -- ~2min on average
        causes = {pain = 1200},
        reduced_by = {"medkit", "ivbag"},
        natural_heal_time = 1800,
        effects = {sway = 0.6, desaturate = 0.25, shiver = 0.4},
        serious = KAHS_SERIOUS
    },

    arsenic_poisoning = {
        name = "Arsenic Poisoning",
        category = "kahsCategorySubstances",
        description = "Your stomach burns and your body is slowly giving out.",
        symptom = "Stomach Cramps",
        symptom_description = "Your stomach burns and cramps, with a metal taste in your mouth.",
        symptom_icon = "other",
        diagnose_level = 3,
        icon = "infected",
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_POISON,
        onset = 120,
        speed_mul = 0.8,
        health_drop_by = 1,
        health_drop_delay = 4,
        stamina_mul = 0.6,
        -- ~1min on average
        causes = {pain = 600},
        reduced_by = {"ivbag"},
        healed_by = {"medkit"},
        natural_heal_time = 1200,
        effects = {tint = Color(170, 200, 60), tint_amount = 0.15, sway = 1, blur = 0.2, warp = 0.5},
        serious = KAHS_SERIOUS
    },

    strychnine_poisoning = {
        name = "Strychnine Poisoning",
        category = "kahsCategorySubstances",
        description = "Every muscle cramps at once. Sedatives calm the convulsions.",
        symptom = "Muscle Spasms",
        symptom_description = "Your muscles twitch and lock up on their own.",
        symptom_icon = "bolt",
        diagnose_level = 3,
        icon = "bolt",
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_POISON,
        onset = 45,
        speed_mul = 0.6,
        no_sprint = true,
        no_jump = true,
        health_drop_by = 1,
        health_drop_delay = 2,
        aim_sway = 2,
        -- ~1min on average
        causes = {paralysis = 600},
        reduced_by = {"sedative", "levetiracetam"},
        healed_by = {"medkit"},
        natural_heal_time = 600,
        effects = {sway = 2.5, pulse = 0.3, shiver = 1},
        serious = KAHS_SERIOUS
    },

    digitalis_poisoning = {
        name = "Digitalis Poisoning",
        category = "kahsCategorySubstances",
        description = "Your heart loses its rhythm. It skips, races and might just stop.",
        symptom = "Skipping Heart",
        symptom_description = "Your heart skips and stumbles, and everything has a yellow glow.",
        symptom_icon = "heart",
        diagnose_level = 3,
        icon = "heart",
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_POISON,
        onset = 30,
        speed_mul = 0.75,
        no_sprint = true,
        health_drop_by = 1,
        health_drop_delay = 3,
        stamina_mul = 0.4,
        reduced_by = {"ivbag"},
        healed_by = {"medkit"},
        natural_heal_time = 900,
        effects = {pulse = 0.5, vignette = 0.3, tint = Color(255, 220, 80), tint_amount = 0.12, glow = Color(255, 220, 80), glow_amount = 0.35},
        serious = KAHS_SERIOUS
    },

    -- legs and arms come from falls and hits to that hitgroup
    broken_leg = {
        name = "Broken Leg",
        category = "kahsCategoryInjuries",
        description = "A broken bone in the leg. You can't run or jump until it heals.",
        symptom = "Leg Pain",
        symptom_description = "Your leg hurts badly and won't take your weight.",
        symptom_icon = "pain",
        diagnose_level = 2,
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
        category = "kahsCategoryInjuries",
        description = "A broken bone in the arm. Your aim shakes and you can't hold rifles or other two-handed weapons until it heals.",
        symptom = "Arm Pain",
        symptom_description = "Your arm hurts and your grip keeps shaking.",
        symptom_icon = "pain",
        diagnose_level = 2,
        icon = "bone",
        aim_sway = 1.5,
        no_two_handed = true,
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
        category = "kahsCategoryInjuries",
        description = "A hard hit to the head. Blurry vision and trouble staying steady.",
        symptom = "Dizziness",
        symptom_description = "Your head pounds and your vision won't settle.",
        symptom_icon = "concussion",
        diagnose_level = 2,
        icon = "concussion",
        speed_mul = 0.9,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        aim_sway = 0.8,
        reduced_by = {"time", "sleeping", "paracetamol"},
        natural_heal_time = 600,
        effects = {blur = 0.5, sway = 1.5, vignette = 0.2, warp = 0.6, specks = Color(225, 228, 220), specks_amount = 0.4},
        serious = KAHS_SEMI_SERIOUS
    },

-- Statuses gained by other active owned statuses
    psychosis = {
        name = "Psychosis",
        category = "kahsCategoryMind",
        description = "You can no longer trust what you see and hear.",
        symptom = "Unease",
        symptom_description = "Something feels wrong with what you see and hear.",
        symptom_icon = "eye",
        diagnose_level = 4,
        icon = "eye",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time", "alcohol", "sleeping", "sedative"},
        healed_by = {"haloperidol"},
        natural_heal_time = 1000,
        effects = {tint = Color(140, 60, 200), tint_amount = 0.2, sway = 0.5, warp = 0.5, glow = Color(110, 40, 170), glow_amount = 0.25},
        serious = KAHS_SERIOUS
    },

    -- always gets applied if any owned status has bleeds = true and isnt treated
    bloodloss = {
        name = "Bloodloss",
        category = "kahsCategoryComplications",
        description = "You have lost a lot of blood. Your vision fades and you weaken.",
        symptom = "Lightheadedness",
        symptom_description = "You feel faint, cold and weak.",
        symptom_icon = "warning",
        diagnose_level = 1,
        icon = "bleeding",
        speed_mul = 0.85,
        health_drop_by = 1,
        health_drop_delay = 4,
        can_get_infected = false,
        bleeds = false,
        can_kill = true,
        dmg_type = DMG_SLASH,
        reduced_by = {"time", "bloodbag", "bloodbag_replika", "tourniquet"},
        healed_by = {"bandage", "medkit", "repair_spray", "repair_patch", "hemostatic"},
        natural_heal_time = 1000,
        effects = {desaturate = 0.6, vignette = 0.3, breathe = 0.4, specks = Color(225, 228, 220), specks_amount = 0.5},
        serious = KAHS_SERIOUS
    },

    -- chance to appear when any owned status has can_get_infected
    infection = {
        name = "Infection",
        category = "kahsCategoryComplications",
        description = "A wound has festered. Fever and weakness set in without antibiotics.",
        symptom = "Fever",
        symptom_description = "You feel hot, weak and sick.",
        symptom_icon = "other",
        diagnose_level = 2,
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
        -- the chest catches it too, a cough keeps coming back while infected (~1min on average)
        causes = {cough = 600},
        effects = {tint = Color(170, 200, 60), tint_amount = 0.12, sway = 0.3, shiver = 0.3, glow = Color(200, 120, 50), glow_amount = 0.2},
        serious = KAHS_SEMI_SERIOUS
    },

    -- caught at random or from other people, see sv_virus.lua
    virus = {
        name = "Virus",
        category = "kahsCategoryComplications",
        description = "A contagious virus. Antibiotics do nothing against it, rest and keep away from others until it passes.",
        symptom = "Feverish",
        symptom_description = "You feel hot, tired and achy.",
        symptom_icon = "other",
        diagnose_level = 2,
        icon = "infected",
        speed_mul = 0.9,
        health_drop_by = 1,
        health_drop_delay = 20,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.8,
        contagious = true,
        reduced_by = {"time", "sleeping", "paracetamol", "ibuprofen", "aspirin", "ivbag"},
        natural_heal_time = 1800,
        -- coughing is what spreads it the most (~30s on average until it starts)
        causes = {cough = 300},
        effects = {tint = Color(170, 200, 60), tint_amount = 0.08, sway = 0.2, shiver = 0.25, glow = Color(200, 120, 50), glow_amount = 0.15},
        serious = KAHS_SEMI_SERIOUS
    },

    cough = {
        name = "Cough",
        category = "kahsCategoryComplications",
        description = "A wracking cough that gives away where you are. Cough syrup settles it.",
        symptom = "Coughing",
        symptom_description = "You can't stop coughing.",
        symptom_icon = "lungs",
        diagnose_level = 1,
        icon = "lungs",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.85,
        coughs = true,
        reduced_by = {"time", "sleeping"},
        healed_by = {"cough_syrup", "amoxicillin"},
        natural_heal_time = 600,
        serious = KAHS_MILD
    },

    -- appears when oxygen generators fail
    oxygen_low = {
        name = "Oxygen Low",
        category = "kahsCategoryEnvironment",
        description = "Not enough air. Your vision closes in as you suffocate.",
        symptom = "Breathlessness",
        symptom_description = "You can't get enough air.",
        symptom_icon = "lungs",
        diagnose_level = 1,
        icon = "lungs",
        speed_mul = 0.7,
        no_sprint = true,
        health_drop_by = 1,
        health_drop_delay = 1.5,
        can_get_infected = false,
        bleeds = false,
        dmg_type = DMG_DROWN,
        can_kill = true,
        effects = {vignette = 0.6, desaturate = 0.4, blur = 0.3, breathe = 0.9, specks = Color(225, 228, 220), specks_amount = 0.5},
        serious = KAHS_SERIOUS
    },

    -- these four come from the air, heating and water of the maintenance department
    stale_air = {
        name = "Stale Air",
        category = "kahsCategoryEnvironment",
        description = "The air is running out. You get tired faster.",
        known = true,
        icon = "lungs",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.8,
        effects = {vignette = 0.1, breathe = 0.25},
        serious = KAHS_MILD
    },

    chilled = {
        name = "Chilled",
        category = "kahsCategoryEnvironment",
        description = "You are cold and shivering. Warm up somewhere, or take a hot shower.",
        known = true,
        icon = "other",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.85,
        aim_sway = 0.3,
        reduced_by = {"time"},
        natural_heal_time = 120,
        effects = {tint = Color(150, 200, 245), tint_amount = 0.05, frost = 1, shiver = 0.25},
        serious = KAHS_MILD
    },

    freezing = {
        name = "Freezing",
        category = "kahsCategoryEnvironment",
        description = "You can barely feel your hands. Staying here will slowly hurt you.",
        known = true,
        icon = "warning",
        speed_mul = 0.85,
        health_drop_by = 1,
        health_drop_delay = 12,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.7,
        aim_sway = 0.8,
        effects = {tint = Color(150, 200, 245), tint_amount = 0.12, desaturate = 0.25, frost = 2.5, shiver = 0.7},
        serious = KAHS_SEMI_SERIOUS
    },

    dirty = {
        name = "Dirty",
        category = "kahsCategoryEnvironment",
        description = "You haven't washed in a long time. You tire faster and people notice. Take a shower.",
        known = true,
        icon = "other",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        needs_config = "hygieneEnabled",
        no_timer = true,
        stamina_mul = 0.85,
        serious = KAHS_MILD
    },
    refreshed = {
        name = "Refreshed",
        category = "kahsCategoryMind",
        description = "A warm shower did you good. You tire more slowly.",
        known = true,
        icon = "mood",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 1.15,
        reduced_by = {"time"},
        natural_heal_time = 900,
        serious = false
    },

    paralysis = {
        name = "Paralysis",
        category = "kahsCategoryEnvironment",
        description = "Your muscles barely respond. You can only shuffle along.",
        symptom = "Numbness",
        symptom_description = "Your muscles barely respond.",
        symptom_icon = "bolt",
        diagnose_level = 3,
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
        reduced_by = {"time", "levetiracetam", "adrenaline"},
        natural_heal_time = 1200,
        effects = {vignette = 0.4},
        serious = KAHS_SEMI_SERIOUS
    },

    nerve_damage = {
        name = "Nerve Damage",
        category = "kahsCategoryEnvironment",
        description = "Damaged nerves make your body shake and slow down.",
        symptom = "Tremors",
        symptom_description = "Your body shakes and won't do what you tell it.",
        symptom_icon = "bolt",
        diagnose_level = 4,
        icon = "bolt",
        speed_mul = 0.6,
        health_drop_by = 1,
        health_drop_delay = 12,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.5,
        aim_sway = 1,
        effects = {sway = 1, shiver = 0.6},
        serious = KAHS_SEMI_SERIOUS
    },

    radiation = {
        name = "Radiation",
        category = "kahsCategoryEnvironment",
        description = "Radiation sickness. Your body slowly breaks down.",
        symptom = "Sickness",
        symptom_description = "Nausea and a weakness that seems to come from your bones.",
        symptom_icon = "other",
        diagnose_level = 3,
        icon = "radiation",
        speed_mul = 0.95,
        health_drop_by = 1,
        health_drop_delay = 10,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time"},
        natural_heal_time = 3000,
        effects = {tint = Color(90, 255, 90), tint_amount = 0.15, specks = Color(190, 255, 170), specks_amount = 1},
        serious = KAHS_SEMI_SERIOUS
    },


-- HARMLESS STATUSES
    shock = {
        name = "Shock",
        category = "kahsCategoryComplications",
        description = "Your body is in shock from being hurt. Everything feels distant.",
        known = true,
        icon = "warning",
        speed_mul = 0.95,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.9,
        reduced_by = {"time", "sleeping", "sedative"},
        healed_by = {"alcohol", "adrenaline"},
        natural_heal_time = 600,
        effects = {blur = 0.15, desaturate = 0.15},
        serious = KAHS_MILD
    },

    pain = {
        name = "Pain",
        category = "kahsCategoryComplications",
        description = "It hurts. Painkillers help.",
        known = true,
        icon = "pain",
        speed_mul = 0.95,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.9,
        reduced_by = {"time", "sleeping"},
        healed_by = {"ibuprofen", "paracetamol", "aspirin", "analgesics", "heroin", "medkit", "repair_spray", "repair_patch", "alcohol", "expired_meds"},
        natural_heal_time = 600,
        effects = {pulse = 0.2},
        serious = KAHS_MILD
    },

-- Statuses that slowly rise and fall, the sanity plugin moves their levels
    persona_degradation = {
        name = "Persona Degradation",
        category = "kahsCategoryMind",
        description = "The neural pattern is coming apart and Gestalt memories are surfacing. Habits and Fetish objects hold it back, from 75% on only a calibration pod can turn it around.",
        symptom = "Restlessness",
        symptom_description = "Thoughts that don't feel like your own.",
        symptom_icon = "mood",
        diagnose_level = 2,
        icon = "eye",
        progressive = true,
        replika_only = true,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.8,
        aim_sway = 1,
        reduced_by = {"sleeping"},
        effects = {desaturate = 0.5, sway = 1, tint = Color(200, 30, 30), tint_amount = 0.15},
        serious = KAHS_SEMI_SERIOUS
    },

    bioresonant_sickness = {
        name = "Bioresonant Sickness",
        category = "kahsCategoryMind",
        description = "Strong bioresonance presses on the mind and body. It fades once you get away from the source.",
        symptom = "Pressure in the Head",
        symptom_description = "A dull pressure behind your eyes, and a faint static.",
        symptom_icon = "concussion",
        diagnose_level = 3,
        icon = "concussion",
        progressive = true,
        medicine_drop = 20,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        speed_mul = 0.75,
        stamina_mul = 0.7,
        reduced_by = {"time", "sleeping", "sedative"},
        effects = {blur = 0.4, sway = 1.5, vignette = 0.5, warp = 0.6, specks = Color(200, 40, 40), specks_amount = 0.7},
        serious = KAHS_SEMI_SERIOUS
    },

    -- the corruption plugin moves its level
    corruption = {
        name = "Corruption",
        category = "kahsCategoryMind",
        description = "Something else is writing itself into the neural pattern, and the body follows. Below 50% it fades once the source is gone, from there on it only gets worse. Neural dampeners hold it back, a calibration pod can turn it around.",
        symptom = "Rhythm in the Head",
        symptom_description = "A steady beat behind your thoughts, and an itch under the shell.",
        symptom_icon = "rhythm",
        diagnose_level = 3,
        icon = "eye",
        progressive = true,
        replika_only = true,
        needs_config = "corruptionEnabled",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        aim_sway = 1,
        effects = {vignette = 0.4, sway = 1, warp = 0.35, tint = Color(160, 10, 20), tint_amount = 0.2, specks = Color(120, 10, 15), specks_amount = 0.5},
        serious = KAHS_SEMI_SERIOUS
    },

    -- raised and lowered by the panic plugin
    panic = {
        name = "Panic",
        category = "kahsCategoryMind",
        description = "Your heart races and your hands shake. Get somewhere quiet, stay close to calm people or smoke a cigarette.",
        known = true,
        icon = "heart",
        progressive = true,
        medicine_drop = 50,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.8,
        aim_sway = 1.4,
        reduced_by = {"sedative", "alcohol", "nicotine"},
        effects = {pulse = 0.35, shiver = 0.4, vignette = 0.4},
        serious = KAHS_MILD
    },

-- SELF RP STATUSES
    depression = {
        name = "Depression",
        category = "kahsCategoryMind",
        description = "A heavy, lasting low mood.",
        symptom = "Low Mood",
        symptom_description = "A heaviness that doesn't lift.",
        symptom_icon = "mood",
        diagnose_level = 2,
        icon = "mood",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time", "sleeping", "company", "ssri"},
        healed_by = {"alcohol"},
        natural_heal_time = 2000,
        effects = {desaturate = 0.3},
        serious = KAHS_MILD
    },

    sadness = {
        name = "Sadness",
        category = "kahsCategoryMind",
        description = "You feel down.",
        known = true,
        icon = "mood",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        reduced_by = {"time", "sleeping", "company"},
        healed_by = {"alcohol"},
        natural_heal_time = 2000,
        effects = {desaturate = 0.2},
        serious = KAHS_MILD
    },

-- TIREDNESS, given and removed by maya_sleep.lua, the numbers are first guesses
    tired = {
        name = "Tired",
        category = "kahsCategoryMind",
        description = "You could use some sleep.",
        known = true,
        needs_config = "sleepSystemEnabled",
        no_timer = true,
        icon = "eye",
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.9,
        reduced_by = {"sleeping"},
        effects = {vignette = 0.1},
        serious = KAHS_MILD
    },

    very_tired = {
        name = "Very Tired",
        category = "kahsCategoryMind",
        description = "Your eyes keep closing and it gets hard to focus.",
        known = true,
        needs_config = "sleepSystemEnabled",
        no_timer = true,
        icon = "eye",
        speed_mul = 0.95,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.75,
        aim_sway = 0.3,
        reduced_by = {"sleeping"},
        effects = {blur = 0.15, vignette = 0.2, desaturate = 0.1, drowsy = 0.4},
        serious = KAHS_MILD
    },

    exhausted = {
        name = "Exhausted",
        category = "kahsCategoryMind",
        description = "You can barely stay awake and might pass out. You need to sleep.",
        known = true,
        needs_config = "sleepSystemEnabled",
        no_timer = true,
        icon = "eye",
        speed_mul = 0.85,
        no_sprint = true,
        health_drop_by = false,
        can_get_infected = false,
        bleeds = false,
        can_kill = false,
        stamina_mul = 0.5,
        aim_sway = 0.6,
        reduced_by = {"sleeping"},
        effects = {blur = 0.3, vignette = 0.35, desaturate = 0.2, drowsy = 0.8},
        serious = KAHS_SEMI_SERIOUS
    },
}
