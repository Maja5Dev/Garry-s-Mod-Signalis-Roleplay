local PLUGIN = PLUGIN

PLUGIN.name = "ARC9 Support"
PLUGIN.author = "Maya"
PLUGIN.description = "Hides crosshairs except for a dot in third person, and puts the settings of ARC9 weapons into the config and options menus."

local CATEGORY = "ARC9 Weapons"

ix.lang.AddTable("english", {
	optCrosshair = "Show crosshairs",
	optdCrosshair = "Shows a dot where ARC9 weapons aim in third person, and the crosshairs of other weapons and hands if the server allows them.",
	optArc9AimBlur = "Blur while aiming",
	optdArc9AimBlur = "Blurs the weapon while you aim down its sights.",
	optArc9ScopeBlur = "Blur around scopes",
	optdArc9ScopeBlur = "Blurs everything around a scope while you look through it.",
	optArc9ReloadBlur = "Blur while reloading",
	optdArc9ReloadBlur = "Blurs the background while you reload.",
	optArc9Hud = "Weapon HUD",
	optdArc9Hud = "Shows the ammo and fire mode of ARC9 weapons. The normal ammo counter is used without it.",
	optArc9HudCompact = "Compact weapon HUD",
	optdArc9HudCompact = "Makes the HUD of ARC9 weapons smaller.",
	optArc9ToggleAim = "Toggle aiming",
	optdArc9ToggleAim = "Press the button once to aim instead of holding it.",
	optArc9AutoReload = "Reload automatically",
	optdArc9AutoReload = "Reloads when the magazine is empty.",
	optArc9Fov = "Weapon field of view",
	optdArc9Fov = "Higher numbers move the weapon further away from the screen.",
	optArc9CameraShake = "Camera movement",
	optdArc9CameraShake = "How much weapon animations, like reloading, move the camera.",
	optArc9CameraBob = "Camera bobbing",
	optdArc9CameraBob = "Moves the camera while you run with a weapon.",
	optArc9MuzzleLight = "Muzzle flash light",
	optdArc9MuzzleLight = "Shots light up what's around you.",
	optArc9Hands = "Hands of others",
	optdArc9Hands = "Moves the hands of other players to where they hold their weapon. Turn it off for more FPS."
})

-- for everything else that Helix draws crosshairs for, ARC9 weapons only have their dot in third person
ix.config.Add("crosshairs", false, "Whether players can see crosshairs for the hands and weapons that aren't from ARC9. ARC9 weapons always have a dot, but only in third person.", nil, {
	category = CATEGORY
})

ix.option.Add("crosshair", ix.type.bool, true, {
	category = CATEGORY
})

-- convar: the ARC9 setting without arc9_
-- bInvert: the convar turns something off
local CONFIGS = {
	arc9Hud = {convar = "hud_force_disable", default = true, bInvert = true,
		description = "Whether players can use the HUD of ARC9 weapons. The normal ammo counter is used without it."},
	arc9Customization = {convar = "atts_nocustomize", default = true, bInvert = true,
		description = "Whether players can change the attachments of their weapon."},
	arc9FreeAttachments = {convar = "free_atts", default = true,
		description = "Whether players can use all attachments without owning them."},
	arc9Damage = {convar = "mod_damage", default = 1, max = 10,
		description = "Multiplies the damage of ARC9 weapons."},
	arc9HeadshotDamage = {convar = "mod_headshotdamage", default = 1, max = 10,
		description = "Multiplies the extra damage of headshots with ARC9 weapons."},
	arc9Recoil = {convar = "mod_recoil", default = 1, max = 10,
		description = "Multiplies the recoil of ARC9 weapons."},
	arc9VisualRecoil = {convar = "mod_visualrecoil", default = 1, max = 10,
		description = "Multiplies how much ARC9 weapons move on the screen when they are fired."},
	arc9Spread = {convar = "mod_spread", default = 1, max = 10,
		description = "Multiplies the spread of ARC9 weapons."},
	arc9AimTime = {convar = "mod_adstime", default = 1, max = 10,
		description = "Multiplies how long it takes to aim with ARC9 weapons."},
	arc9Malfunctions = {convar = "mod_malfunction", default = 1, max = 10,
		description = "Multiplies how often ARC9 weapons jam, for those that can. 0 turns it off."},
	arc9Overheating = {convar = "mod_overheat", default = true,
		description = "Whether ARC9 weapons can overheat, for those that support it."},
	arc9Sway = {convar = "mod_sway", default = true,
		description = "Whether ARC9 weapons sway while aiming."},
	arc9FreeAim = {convar = "mod_freeaim", default = false,
		description = "Whether ARC9 weapons can point away from the middle of the screen."},
	arc9NearWall = {convar = "mod_nearwall", default = true,
		description = "Whether ARC9 weapons are lowered in front of walls."},
	arc9Peeking = {convar = "mod_peek", default = true,
		description = "Whether players can look over the sights while aiming."},
	arc9BulletPhysics = {convar = "bullet_physics", default = true,
		description = "Whether the bullets of ARC9 weapons take time to arrive and drop on the way."},
	arc9Ricochet = {convar = "ricochet", default = true,
		description = "Whether the bullets of ARC9 weapons can bounce off of surfaces."},
	arc9InfiniteAmmo = {convar = "infinite_ammo", default = false,
		description = "Whether ARC9 weapons never use up ammo."}
}

-- bOverride: our default is used until a player changes it, for others what they've set in the menu of ARC9 is kept
local OPTIONS = {
	arc9AimBlur = {convar = "fx_adsblur_new", default = false, bOverride = true},
	arc9ScopeBlur = {convar = "fx_rtblur", default = false},
	arc9ReloadBlur = {convar = "fx_reloadblur", default = false},
	arc9Hud = {convar = "hud_arc9", default = true},
	arc9HudCompact = {convar = "hud_compact", default = false},
	arc9ToggleAim = {convar = "toggleads", default = false},
	arc9AutoReload = {convar = "autoreload", default = false},
	arc9Fov = {convar = "fov", default = 0, min = -40, max = 40, decimals = 0},
	arc9CameraShake = {convar = "vm_camstrength", default = 1, max = 3},
	arc9CameraBob = {convar = "vm_cambob", default = true},
	arc9MuzzleLight = {convar = "muzzle_light", default = true},
	arc9Hands = {convar = "tpik_others", default = true}
}

-- The convars have the last word, so changes in the menu of ARC9 also show up in the menus of Helix
local function GetValue(info)
	local convar = GetConVar("arc9_" .. info.convar)
	if (!convar) then return end

	if (isbool(info.default)) then
		return convar:GetBool() != (info.bInvert == true)
	end

	return math.Round(convar:GetFloat(), info.decimals or 1)
end

local function SetValue(info, value)
	local convar = GetConVar("arc9_" .. info.convar)
	if (!convar or GetValue(info) == value) then return end

	if (isbool(value)) then
		value = value != (info.bInvert == true) and "1" or "0"
	end

	if (CLIENT) then
		-- SetString can error here with "attempted to modify ConVar not created by Lua"
		RunConsoleCommand("arc9_" .. info.convar, tostring(value))
	else
		convar:SetString(tostring(value))
	end
end

-- Calls the function with the name and new value when one of the convars changes
local function WatchConvars(list, callback)
	for key, info in pairs(list) do
		cvars.AddChangeCallback("arc9_" .. info.convar, function()
			local value = GetValue(info)

			if (PLUGIN.bLoaded and value != nil) then
				callback(key, value)
			end
		end, "ixArc9Support" .. key)
	end
end

if (ARC9) then
	for key, info in pairs(CONFIGS) do
		ix.config.Add(key, info.default, info.description, function(_, value)
			if (SERVER) then
				SetValue(info, value)

				-- weapons remember their stats
				timer.Create("ixArc9Support", 0.5, 1, PLUGIN.RefreshWeapons)
			end
		end, {
			category = CATEGORY,
			min = info.min or 0, max = info.max, decimals = info.decimals or 1
		})
	end

	for key, info in pairs(OPTIONS) do
		ix.option.Add(key, ix.util.GetTypeFromValue(info.default), info.default, {
			category = CATEGORY,
			min = info.min or 0, max = info.max, decimals = info.decimals or 1,
			OnChanged = function(_, value)
				SetValue(info, value)
			end
		})
	end
end

if (SERVER) then
	function PLUGIN.RefreshWeapons()
		ARC9.InvalidateAll()

		net.Start("ARC9_InvalidateAll_ToClients")
		net.Broadcast()
	end

	function PLUGIN:InitPostEntity()
		if (!ARC9) then return end

		for key, info in pairs(CONFIGS) do
			local value = GetValue(info)
			if (value == nil) then continue end

			-- the config is used if only that was changed, otherwise what's already set for ARC9
			if (value == info.default) then
				SetValue(info, ix.config.Get(key))
			else
				ix.config.stored[key].value = value
			end
		end

		self.bLoaded = true

		WatchConvars(CONFIGS, function(key, value)
			if (ix.config.Get(key) != value) then
				ix.config.Set(key, value)
			end
		end)
	end

	return
end

function PLUGIN:InitPostEntity()
	if (!ARC9) then return end

	for key, info in pairs(OPTIONS) do
		local value = GetValue(info)
		if (value == nil) then continue end

		if (ix.option.client[key] != nil) then
			SetValue(info, ix.option.client[key])
		elseif (info.bOverride) then
			ix.option.Set(key, info.default)
		else
			ix.option.client[key] = value
		end
	end

	self.bLoaded = true

	WatchConvars(OPTIONS, function(key, value)
		if (ix.option.Get(key) != value) then
			ix.option.Set(key, value)
		end
	end)
end

function PLUGIN:ShouldDrawCrosshair(client, weapon)
	-- the area editor needs it
	if (ix.area and ix.area.bEditing) then return end

	-- they get the dot below instead
	if (IsValid(weapon) and weapon.ARC9) then
		return false
	end

	if (!ix.config.Get("crosshairs", false) or !ix.option.Get("crosshair", true)) then
		return false
	end
end

local DOT_SIZE = 4

function PLUGIN:HUDPaint()
	if (!ix.option.Get("crosshair", true)) then return end

	local client = LocalPlayer()
	local weapon = client:GetActiveWeapon()

	if (!IsValid(weapon) or !weapon.ARC9 or weapon:GetCustomize()) then return end
	-- only in third person, and a lowered weapon doesn't point to where the camera looks
	if (!client:CanOverrideView() or client:GetViewEntity() != client or !client:IsWepRaised()) then return end

	-- where the bullet goes, which isn't always the middle of the screen
	local position, angles = weapon:GetShootPos()
	local screen = util.TraceLine({
		start = position,
		endpos = position + angles:Forward() * 9000,
		mask = MASK_SHOT,
		filter = client
	}).HitPos:ToScreen()

	if (!screen.visible) then return end

	local x = math.Round(screen.x - DOT_SIZE / 2)
	local y = math.Round(screen.y - DOT_SIZE / 2)

	surface.SetDrawColor(0, 0, 0, 120)
	surface.DrawRect(x - 1, y - 1, DOT_SIZE + 2, DOT_SIZE + 2)

	surface.SetDrawColor(255, 255, 255, 200)
	surface.DrawRect(x, y, DOT_SIZE, DOT_SIZE)
end

-- ARC9 has its own ammo counter
function PLUGIN:CanDrawAmmoHUD(weapon)
	if (weapon.ARC9 and ARC9.ShouldDrawHUD()) then
		return false
	end
end
