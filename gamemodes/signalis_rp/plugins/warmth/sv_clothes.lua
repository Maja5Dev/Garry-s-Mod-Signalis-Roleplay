
local PLUGIN = PLUGIN

-- How many degrees colder it can be before someone in these clothes gets cold. A snowy day on Leng feels like about -32
-- degrees and a blizzard like -45, so with the default warmthMinTemp of 10 only winter clothes are enough.
local THIN = 0
local SHIRT = 5
local NORMAL = 10 -- everything that isn't listed
local SWEATER = 15
local PONCHO = 20
local COAT = 25
local WINTER = 45

local REPLIKA_BONUS = 15 -- they're built for worse places than Gestalts

local SUITS_WITH_COATS = {[0] = {[4] = COAT, [5] = COAT, [6] = COAT, [7] = COAT}}
local FIELD_UNIFORM = {[0] = {[1] = COAT}}

-- What the clothes of a model are worth, by the file name of the model. Either one number for all of them or
-- [bodygroup] = {[value] = insulation}, the warmest one counts. What the values look like is written in schema/classes
local CLOTHES = {
	-- generic Gestalts
	gestalt_f = {[10] = {[1] = SWEATER}},
	gestalt_civilian_f = {[4] = {[2] = PONCHO}},
	gestalt_civilian_m = SUITS_WITH_COATS,
	gestalt_casual_f = {
		[0] = {[0] = SWEATER, [1] = SHIRT, [2] = THIN, [3] = THIN, [6] = THIN}
	},
	gestalt_casual_m = {
		[0] = {[0] = SWEATER, [1] = SHIRT, [2] = SHIRT, [3] = THIN, [6] = SHIRT, [8] = SWEATER}
	},
	gestalt_outdoor_f = {
		[0] = {[0] = SHIRT, [1] = SWEATER, [2] = THIN, [4] = COAT},
		[10] = {[1] = NORMAL, [2] = WINTER, [3] = WINTER, [4] = COAT}
	},
	gestalt_outdoor_m = {
		[0] = {[0] = SHIRT, [1] = SWEATER, [2] = THIN},
		[10] = {[1] = NORMAL, [2] = WINTER, [3] = WINTER, [4] = COAT}
	},
	imp_civilian_m = SUITS_WITH_COATS,

	-- soldiers and other factions
	imp_officer_f = {[11] = {[1] = COAT}},
	imp_officer_m = FIELD_UNIFORM,
	vance_marine_m = FIELD_UNIFORM,
	nat_guard_m = FIELD_UNIFORM,
	nat_guard_f = COAT,
	alf_fighter_f = SWEATER,
	alf_fighter_m = SWEATER,
	choir_cultist_f = SWEATER,
	choir_cultist_m = SWEATER,
	duke_courtier = {[12] = {[0] = COAT}},
	duke_vanekestrel = {[11] = {[0] = COAT}},
	psou_heavy_m = PONCHO,
	vult_crew = COAT,
	vult_raider_f = {[11] = {[0] = PONCHO, [1] = SHIRT}},
	vult_solis = {[11] = {[0] = COAT}},

	-- Replikas
	alf_lstr = FIELD_UNIFORM,
	alf_tunneler = COAT,
	shortwave = {[11] = {[1] = WINTER}},

	-- characters
	adele = {[10] = {[1] = COAT}},
	dilana = {[10] = {[1] = COAT}},
	helga = {[11] = {[1] = COAT}, [12] = {[1] = PONCHO}},
	odilia = {[10] = {[1] = COAT}},
	somin = {[10] = {[1] = COAT}}
}

-- item uniqueID = what it adds while it's equipped
PLUGIN.insulation = {
	thermal_underwear = 30,
	ava_suit = 45,

	armor_arar = 5,
	armor_eulr = 5,
	armor_fklr = 5,
	armor_gestalt = 5,
	armor_klbr = 5,
	armor_kncr = 5,
	armor_lstr = 5,
	armor_replika = 5,
	armor_star = 5,
	armor_stcr = 5,
	armor_stcr_imperial = 5,
	heavy_exo = 5,
	psouarmor_gestalt = 5,
	psouarmor_gestaltexo = 5,
	psouarmor_replika = 5,

	assaultpolyhelmet = 3,
	gasmask = 3,
	helmet_arar = 3,
	helmet_tier1 = 3,
	helmet_tier2 = 3,
	helmet_tier3 = 3,
	mashka = 3,
	mask_star = 3,
	pilotka = 3,
	standardpolyhelmet = 3
}

local function GetClothesInsulation(client)
	local model = Schema:GetNormalModel(client:GetModel():lower())
	local clothes = CLOTHES[string.StripExtension(string.GetFileFromFilename(model))]

	if (!istable(clothes)) then
		return clothes or NORMAL
	end

	local best

	for index, values in pairs(clothes) do
		local insulation = values[client:GetBodygroup(index)]

		if (insulation) then
			best = math.max(best or 0, insulation)
		end
	end

	return best or NORMAL
end

-- Everything they're wearing together, in degrees
function PLUGIN:GetInsulation(client)
	local insulation = GetClothesInsulation(client) + (client:IsReplika() and REPLIKA_BONUS or 0)

	for _, item in pairs(client:GetCharacter():GetInventory():GetItems()) do
		if (self.insulation[item.uniqueID] and item:GetData("equip")) then
			insulation = insulation + self.insulation[item.uniqueID]
		end
	end

	return insulation
end
