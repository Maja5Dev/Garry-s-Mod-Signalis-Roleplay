local PLUGIN = PLUGIN

-- the lowest detail the game allows without sv_cheats
local LOW_LOD = 2

function PLUGIN:IsPSXEnabled()
	return ix.config.Get("psxEnabled", true) and ix.option.Get("psxEnabled", true)
end

local function setConVar(name, value)
	if GetConVar(name):GetString() != value then
		RunConsoleCommand(name, value)
	end
end

-- value is nil to go back to what the game normally uses
local function setOverride(name, value)
	setConVar(name, value or GetConVar(name):GetDefault())
end

function PLUGIN:UpdatePSX()
	local bEnabled = self:IsPSXEnabled()

	-- nothing was changed yet, so the player's own settings are left alone
	if !bEnabled and !self.bPSXActive then return end

	self.bPSXActive = bEnabled

	setOverride("r_lod", bEnabled and ix.option.Get("psxLowModels", true) and tostring(LOW_LOD) or nil)
	setOverride("mat_filtertextures", bEnabled and !ix.option.Get("psxFilterTextures", false) and "0" or nil)
	setOverride("mat_filterlightmaps", bEnabled and !ix.option.Get("psxFilterLightmaps", true) and "0" or nil)

	self:UpdateBones()
end

-- the config can change at any time and only arrives after joining
function PLUGIN:Think()
	if IsValid(LocalPlayer()) and self:IsPSXEnabled() != (self.bPSXActive or false) then
		self:UpdatePSX()
	end
end

-- the console variables stay after disconnecting
function PLUGIN:ShutDown()
	if !self.bPSXActive then return end

	setOverride("r_lod")
	setOverride("mat_filtertextures")
	setOverride("mat_filterlightmaps")
end
