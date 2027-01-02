

-- REPLIKA ANIMATIONS
ix.anim.replika = {
	normal = {
		[ACT_MP_STAND_IDLE] = {ACT_IDLE, ACT_IDLE_ANGRY},
		[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_COVER_LOW},
		
		[ACT_MP_WALK] = {"walkunarmed_all", "walkunarmed_all"},
		
		[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH, ACT_WALK_CROUCH_AIM_RIFLE},
		--[ACT_MP_RUN] = {ACT_RUN, ACT_RUN_AIM_RIFLE_STIMULATED},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	pistol = {
		[ACT_MP_STAND_IDLE] = {ACT_IDLE_PISTOL, ACT_IDLE_ANGRY_PISTOL},
		[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_RANGE_AIM_SMG1_LOW},
		[ACT_MP_WALK] = {"walkunarmed_all", ACT_WALK_AIM_PISTOL},
		[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH, ACT_WALK_CROUCH_AIM_RIFLE},
		[ACT_MP_RUN] = {ACT_RUN, ACT_RUN_AIM_PISTOL},
		[ACT_LAND] = {ACT_RESET, ACT_RESET},
		attack = ACT_GESTURE_RANGE_ATTACK_PISTOL,
		reload = ACT_RELOAD_PISTOL
	},
	smg = {
		[ACT_MP_STAND_IDLE] = {ACT_IDLE_SMG1_RELAXED, ACT_IDLE_ANGRY_SMG1},
		[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_RANGE_AIM_SMG1_LOW},
		[ACT_MP_WALK] = {ACT_WALK_RIFLE_RELAXED, ACT_WALK_AIM_RIFLE_STIMULATED},
		[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH_RIFLE, ACT_WALK_CROUCH_AIM_RIFLE},
		[ACT_MP_RUN] = {ACT_RUN_RIFLE_RELAXED, ACT_RUN_AIM_RIFLE_STIMULATED},
		[ACT_LAND] = {ACT_RESET, ACT_RESET},
		attack = ACT_GESTURE_RANGE_ATTACK_SMG1,
		reload = ACT_GESTURE_RELOAD_SMG1
	},
	shotgun = {
		[ACT_MP_STAND_IDLE] = {ACT_IDLE_SHOTGUN_RELAXED, ACT_IDLE_ANGRY_SMG1},
		[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_RANGE_AIM_SMG1_LOW},
		[ACT_MP_WALK] = {ACT_WALK_RIFLE_RELAXED, ACT_WALK_AIM_RIFLE_STIMULATED},
		[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH_RIFLE, ACT_WALK_CROUCH_AIM_RIFLE},
		[ACT_MP_RUN] = {ACT_RUN_RIFLE_RELAXED, ACT_RUN_AIM_RIFLE_STIMULATED},
		[ACT_LAND] = {ACT_RESET, ACT_RESET},
		attack = ACT_GESTURE_RANGE_ATTACK_SHOTGUN
	},
	grenade = {
		[ACT_MP_STAND_IDLE] = {ACT_IDLE, ACT_IDLE_MANNEDGUN},
		[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_RANGE_AIM_SMG1_LOW},
		--[ACT_MP_WALK] = {"walkunarmed_all", ACT_WALK_AIM_PISTOL},
		[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH, ACT_WALK_CROUCH_AIM_RIFLE},
		[ACT_MP_RUN] = {ACT_RUN, ACT_RUN_AIM_PISTOL},
		[ACT_LAND] = {ACT_RESET, ACT_RESET},
		attack = ACT_RANGE_ATTACK_THROW
	},
	melee = {
		[ACT_MP_STAND_IDLE] = {ACT_IDLE},
		[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_COVER_LOW},
		--[ACT_MP_WALK] = {ACT_WALK, ACT_WALK_AIM_RIFLE},
		[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH, ACT_WALK_CROUCH},
		[ACT_MP_RUN] = {ACT_RUN, ACT_RUN},
		[ACT_LAND] = {ACT_RESET, ACT_RESET},
		attack = ACT_MELEE_ATTACK_SWING
	},
	glide = ACT_GLIDE,
	vehicle = ix.anim.citizen_male.vehicle
}

ix.anim.adlr = ix.anim.replika
ix.anim.adlr.pistol = {
	[ACT_MP_STAND_IDLE] = {ACT_IDLE, ACT_RANGE_ATTACK_PISTOL},
	[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_RANGE_AIM_SMG1_LOW},
	--[ACT_MP_WALK] = {ACT_WALK_AIM_PISTOL, ACT_WALK_AIM_PISTOL},
	[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH, ACT_WALK_CROUCH_AIM_RIFLE},
	--[ACT_MP_RUN] = {ACT_RUN, ACT_RUN_AIM_PISTOL},
	[ACT_LAND] = {ACT_RESET, ACT_RESET},
	attack = ACT_GESTURE_RANGE_ATTACK_PISTOL,
	reload = ACT_RELOAD_PISTOL
}
--ix.anim.adlr.pistol = nil

-- the WRNR model only has the animations of regular playermodels, the ones the other replikas use would make it T-pose
local function wrnrHoldType(lowered, raised, attack, reload)
	return {
		[ACT_MP_STAND_IDLE] = {lowered.idle, raised.idle},
		[ACT_MP_CROUCH_IDLE] = {lowered.crouch, raised.crouch},
		[ACT_MP_WALK] = {lowered.walk, raised.walk},
		[ACT_MP_CROUCHWALK] = {lowered.crouchwalk, raised.crouchwalk},
		[ACT_MP_RUN] = {lowered.run, raised.run},
		[ACT_LAND] = {ACT_RESET, ACT_RESET},
		attack = attack,
		reload = reload
	}
end

local function wrnrStance(suffix)
	return {
		idle = _G["ACT_HL2MP_IDLE" .. suffix],
		crouch = _G["ACT_HL2MP_IDLE_CROUCH" .. suffix],
		walk = _G["ACT_HL2MP_WALK" .. suffix],
		crouchwalk = _G["ACT_HL2MP_WALK_CROUCH" .. suffix],
		run = _G["ACT_HL2MP_RUN" .. suffix]
	}
end

local wrnrUnarmed, wrnrPassive = wrnrStance(""), wrnrStance("_PASSIVE")

ix.anim.wrnr = {
	normal = wrnrHoldType(wrnrUnarmed, wrnrUnarmed),
	pistol = wrnrHoldType(wrnrUnarmed, wrnrStance("_PISTOL"), ACT_HL2MP_GESTURE_RANGE_ATTACK_PISTOL, ACT_HL2MP_GESTURE_RELOAD_PISTOL),
	smg = wrnrHoldType(wrnrPassive, wrnrStance("_SMG1"), ACT_HL2MP_GESTURE_RANGE_ATTACK_SMG1, ACT_HL2MP_GESTURE_RELOAD_SMG1),
	shotgun = wrnrHoldType(wrnrPassive, wrnrStance("_SHOTGUN"), ACT_HL2MP_GESTURE_RANGE_ATTACK_SHOTGUN, ACT_HL2MP_GESTURE_RELOAD_SHOTGUN),
	grenade = wrnrHoldType(wrnrUnarmed, wrnrStance("_GRENADE"), ACT_HL2MP_GESTURE_RANGE_ATTACK_GRENADE),
	melee = wrnrHoldType(wrnrUnarmed, wrnrStance("_MELEE"), ACT_HL2MP_GESTURE_RANGE_ATTACK_MELEE),
	glide = ACT_HL2MP_JUMP_SLAM,
	vehicle = ix.anim.citizen_male.vehicle
}

ix.anim.gestalt = {
	normal = {
		[ACT_MP_STAND_IDLE] = {ACT_IDLE, ACT_IDLE_ANGRY},
		[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_COVER_LOW},
		
		[ACT_MP_WALK] = {"walkunarmed_all", "walkunarmed_all"},
		
		[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH, ACT_WALK_CROUCH_AIM_RIFLE},
		--[ACT_MP_RUN] = {ACT_RUN, ACT_RUN_AIM_RIFLE_STIMULATED},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	pistol = {
		[ACT_MP_STAND_IDLE] = {ACT_IDLE_PISTOL, ACT_IDLE_ANGRY_PISTOL},
		[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_RANGE_AIM_SMG1_LOW},
		[ACT_MP_WALK] = {"walkunarmed_all", ACT_WALK_AIM_PISTOL},
		[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH, ACT_WALK_CROUCH_AIM_RIFLE},
		[ACT_MP_RUN] = {ACT_RUN, ACT_RUN_AIM_PISTOL},
		[ACT_LAND] = {ACT_RESET, ACT_RESET},
		attack = ACT_GESTURE_RANGE_ATTACK_PISTOL,
		reload = ACT_RELOAD_PISTOL
	},
	smg = {
		[ACT_MP_STAND_IDLE] = {ACT_IDLE_SMG1_RELAXED, ACT_IDLE_ANGRY_SMG1},
		[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_RANGE_AIM_SMG1_LOW},
		[ACT_MP_WALK] = {ACT_WALK_RIFLE_RELAXED, ACT_WALK_AIM_RIFLE_STIMULATED},
		[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH_RIFLE, ACT_WALK_CROUCH_AIM_RIFLE},
		[ACT_MP_RUN] = {ACT_RUN_RIFLE_RELAXED, ACT_RUN_AIM_RIFLE_STIMULATED},
		[ACT_LAND] = {ACT_RESET, ACT_RESET},
		attack = ACT_GESTURE_RANGE_ATTACK_SMG1,
		reload = ACT_GESTURE_RELOAD_SMG1
	},
	shotgun = {
		[ACT_MP_STAND_IDLE] = {ACT_IDLE_SHOTGUN_RELAXED, ACT_IDLE_ANGRY_SMG1},
		[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_RANGE_AIM_SMG1_LOW},
		[ACT_MP_WALK] = {ACT_WALK_RIFLE_RELAXED, ACT_WALK_AIM_RIFLE_STIMULATED},
		[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH_RIFLE, ACT_WALK_CROUCH_AIM_RIFLE},
		[ACT_MP_RUN] = {ACT_RUN_RIFLE_RELAXED, ACT_RUN_AIM_RIFLE_STIMULATED},
		[ACT_LAND] = {ACT_RESET, ACT_RESET},
		attack = ACT_GESTURE_RANGE_ATTACK_SHOTGUN
	},
	grenade = {
		[ACT_MP_STAND_IDLE] = {ACT_IDLE, ACT_IDLE_MANNEDGUN},
		[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_RANGE_AIM_SMG1_LOW},
		[ACT_MP_WALK] = {"walkunarmed_all", ACT_WALK_AIM_PISTOL},
		[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH, ACT_WALK_CROUCH_AIM_RIFLE},
		[ACT_MP_RUN] = {ACT_RUN, ACT_RUN_AIM_PISTOL},
		[ACT_LAND] = {ACT_RESET, ACT_RESET},
		attack = ACT_RANGE_ATTACK_THROW
	},
	melee = {
		[ACT_MP_STAND_IDLE] = {ACT_IDLE, ACT_IDLE_MANNEDGUN},
		[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_COVER_LOW},
		--[ACT_MP_WALK] = {ACT_WALK, ACT_WALK_AIM_RIFLE},
		[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH, ACT_WALK_CROUCH},
		[ACT_MP_RUN] = {ACT_RUN, ACT_RUN},
		[ACT_LAND] = {ACT_RESET, ACT_RESET},
		attack = ACT_MELEE_ATTACK_SWING
	},
	glide = ACT_GLIDE,
	vehicle = ix.anim.citizen_male.vehicle
}

ix.anim.SetModelClass("models/citric/signalis_adlr/adler_pm.mdl", "adlr")

ix.anim.SetModelClass("models/citric/signalis_stcr/stcr_pm.mdl", "replika")
ix.anim.SetModelClass("models/citric/signalis_fklr/falke_pm.mdl", "replika")
ix.anim.SetModelClass("models/citric/signalis_lstr/elster_pm.mdl", "replika")

ix.anim.SetModelClass("models/voxaid/signalis_star/star_pm.mdl", "replika")
ix.anim.SetModelClass("models/voxaid/signalis_eule/eule_pm.mdl", "replika")
ix.anim.SetModelClass("models/voxaid/araV2/araV2_pm.mdl", "replika")
ix.anim.SetModelClass("models/voxaid/signalis_arar/arar_pm.mdl", "replika")
ix.anim.SetModelClass("models/voxaid/signalis_kolibri/kolibri_pm.mdl", "replika")
ix.anim.SetModelClass("models/voxaid/signalis_mynah/mynah_pm.mdl", "replika")
ix.anim.SetModelClass("models/krizhovnik/kncr2.mdl", "replika")
ix.anim.SetModelClass("models/babylon/habs/abtr/abtr.mdl", "replika")
ix.anim.SetModelClass("models/babylon/habs/sglr/sglr.mdl", "replika")
ix.anim.SetModelClass("models/babylon/habs/tubr/tubr.mdl", "replika")
ix.anim.SetModelClass("models/atukanuva/sptr/sptr_pm.mdl", "replika")
ix.anim.SetModelClass("models/replika/bbls_alkr/alkr_pm.mdl", "replika")
ix.anim.SetModelClass("models/bbls_mnhr/mynah_pm.mdl", "replika")

ix.anim.SetModelClass("models/babylon/habs/wren/wren.mdl", "wrnr")

-- the pacagma models only have the animations of regular playermodels. People use them in PAC3 outfits, where they T-pose without this
for _, name in ipairs({
	"adler/adler", "alina/alina", "arar/arar", "ariane/ariane", "eulr/eulr", "fklr/fklr", "isa/isa", "klbr/klbr", "klbr/cat_klbr",
	"kncr/kncr", "lstr/lstr", "mynah/mynah", "star/star", "stcr/stcr"
}) do
	ix.anim.SetModelClass("models/pacagma/signalis/" .. name .. "_player.mdl", "player")
end

ix.anim.SetModelClass("models/voxaid/alina/alina_pm.mdl", "gestalt")
ix.anim.SetModelClass("models/citric/signalis_ariane/ariane_pm.mdl", "gestalt")
ix.anim.SetModelClass("models/voxaid/isa/isa_pm.mdl", "gestalt")
ix.anim.SetModelClass("models/male/m_geshtalt.mdl", "gestalt")
ix.anim.SetModelClass("models/female/f_geshtalt.mdl", "gestalt")

-- the Maya models from signalis_content_playermodels. Without this they get the animations of citizens and T-pose when walking
for _, name in ipairs({
	"lstr", "adlr", "arar", "eulr", "klbr", "star", "stcr", "mnhr", "fklr", "kncr", "abtr", "sglr", "tubr",
	"wrnr", "sptr", "alkr", "habr", "tblr", "shbr", "hasr", "krhr", "swnr", "stcr_171", "stcr_614", "shortwave",
	"disir", "adda", "atra", "anna", "kasr", "mnhr_bare", "lstr_spezial", "arar_spezial", "lstr_649", "lstr_941",
	"ir", "sera", "sora", "phobos", "saturn", "star_corrupted", "stcr_corrupted", "nat_commissar", "nat_star",
	"nat_stcr", "alf_lstr", "alf_klbr", "alf_tunneler", "choir_conductor", "choir_cantor", "choir_thrall_star",
	"duke_guard_m", "duke_guard_f", "vance_mnhr", "vance_shbr", "vult_crew", "vult_hasr",
	"orlr",
	"star_commander", "lstr_ranger", "stcr_radio", "eulr_medic", "lstr_infiltrator",
	"arar_engineer", "klbr_signal", "eulr_guard", "lstr_assault", "adlr_security"
}) do
	ix.anim.SetModelClass("models/maya/" .. name .. ".mdl", "replika")
	ix.anim.SetModelClass("models/maya/noface/" .. name .. ".mdl", "replika")
end

-- men don't have the pistol animations that gestalts use
for _, name in ipairs({
	"alf_fighter_m", "choir_cultist_m", "choir_thrall", "duke_vanekestrel", "empire_soldier", "gestalt_m", "gestalt_civilian_m",
	"gestalt_officer_m", "gestalt_worker_m", "nat_guard_m", "ocelot", "richter", "soldier", "sorrow",
	"imp_gestalt_m", "imp_civilian_m", "imp_worker_m", "imp_soldier_m", "imp_officer_m",
	"vance_admiral", "vance_marine_m", "vult_raider_m",
	"gestalt_casual_m", "gestalt_outdoor_m", "gestalt_doctor_m", "gestalt_veteran_m", "gestalt_soldier_m"
}) do
	ix.anim.SetModelClass("models/maya/" .. name .. ".mdl", "replika")
	ix.anim.SetModelClass("models/maya/noface/" .. name .. ".mdl", "replika")
end

for _, name in ipairs({
	"gestalt_f", "isa", "ariane", "alina", "gestalt_officer_f", "gestalt_civilian_f", "gestalt_worker_f", "gestalt_mechanic_f", "adele",
	"facilitator", "ulrike", "ilana", "sandra", "wugr", "artemiy", "dilana", "ersel", "helga", "minami",
	"mae", "odilia", "augustina", "somin", "wizefa", "matilda", "sarita", "nat_guard_f", "alf_fighter_f",
	"imp_gestalt_f", "imp_civilian_f", "imp_worker_f", "imp_soldier_f", "imp_officer_f",
	"choir_cultist_f", "duke_courtier", "vance_marine_f", "vult_solis", "vult_raider_f",
	"gestalt_casual_f", "gestalt_outdoor_f", "gestalt_trooper_f"
}) do
	ix.anim.SetModelClass("models/maya/" .. name .. ".mdl", "gestalt")
	ix.anim.SetModelClass("models/maya/noface/" .. name .. ".mdl", "gestalt")
end
