
ITEM.name = "Flashlight module"
ITEM.model = Model("models/eternalis/items/equipment/flashlight.mdl")
ITEM.description = "Shoulder-mounted flashlight module. Powered by internal Replika power supply when installed."
ITEM.skin = 0

ITEM.weight = 0.6
ITEM.equipSlot = "module"

-- Inventory drawing
if (CLIENT) then
	function ITEM:PaintOver(item, w, h)
		if (item:GetData("equip")) then
			surface.SetDrawColor(110, 255, 110, 100)
			surface.DrawRect(w - 14, h - 14, 8, 8)
		end
	end
end

-- The light is drawn by every client from the player's view each frame, so it always sits where they're looking from.
-- A server-side env_projectedtexture stuck to the eyes attachment would follow the crouch animation into vent
-- ceilings and get shadowed out. The server only networks whose light is on.
if SERVER then
	function Remove3DFlashlight(ply)
		if IsValid(ply) then
			ply:SetNetVar("flashlightModule", nil)
		end
	end

	function Create3DFlashlight(ply)
		ply:SetNetVar("flashlightModule", true)
	end

	hook.Add("PlayerSpawn", "FlashlightModule_PlayerSpawn",function(ply)
		Remove3DFlashlight(ply)
	end)

	hook.Add("PlayerDeath", "FlashlightModule_PlayerDeath", function(victim, inflictor, attacker)
		Remove3DFlashlight(victim)
	end)

	hook.Add("PlayerSwitchFlashlight", "BlockFlashLight", function(ply, enabled)
		local items = ply:GetItems()
		if not items then return end

		for k,v in pairs(items) do
			if v.uniqueID == "module_flashlight" and v:GetData("equip") then
				if ply:GetNetVar("flashlightModule") then
					Remove3DFlashlight(ply)
				else
					Create3DFlashlight(ply)
				end

                ply:EmitSound("eternalis/items/interact/switch.wav")

				return false
			end
		end

		return false
	end)
end

if CLIENT then
	local LIGHT_TEXTURE = "eternalis/flashlight/flashlight3"
	local LIGHT_COLOR = Color(230, 230, 200)
	local LIGHT_BRIGHTNESS = 2
	local LIGHT_FOV = 80
	local LIGHT_FAR = 550
	local LIGHT_NEAR = 4

	-- Where the lamp sits relative to the eyes: on the right shoulder, a little forward
	local SHOULDER_RIGHT = 7
	local SHOULDER_DOWN = 6
	local SHOULDER_FORWARD = 4

	local MAX_DISTANCE_SQR = 2500 * 2500
	local lights = {}

	local function GetLightOrigin(ply, angles)
		local eyePos = ply:EyePos()
		local target = eyePos + angles:Right() * SHOULDER_RIGHT - angles:Up() * SHOULDER_DOWN + angles:Forward() * SHOULDER_FORWARD

		-- In a vent the shoulder offset can end up inside the wall, so pull the lamp back towards the eyes until it's
		-- in open air
		local trace = util.TraceLine({
			start = eyePos,
			endpos = target,
			filter = ply,
			mask = MASK_SOLID_BRUSHONLY
		})

		return LerpVector(math.max(trace.Fraction - 0.2, 0), eyePos, target)
	end

	local function CreateLight(ply)
		local light = ProjectedTexture()

		light:SetTexture(LIGHT_TEXTURE)
		light:SetColor(LIGHT_COLOR)
		light:SetBrightness(LIGHT_BRIGHTNESS)
		light:SetFOV(LIGHT_FOV)
		light:SetFarZ(LIGHT_FAR)
		light:SetNearZ(LIGHT_NEAR)
		-- Shadowed lights are expensive and the engine only allows a few, so only your own casts shadows
		light:SetEnableShadows(ply == LocalPlayer())

		return light
	end

	hook.Add("PreRender", "FlashlightModule_PreRender", function()
		local client = LocalPlayer()

		if !IsValid(client) then return end

		local clientPos = client:GetPos()

		for _, ply in ipairs(player.GetAll()) do
			local light = lights[ply]
			local bOn = ply:Alive() and ply:GetNetVar("flashlightModule") and !ply:IsDormant() and
				(ply == client or ply:GetPos():DistToSqr(clientPos) < MAX_DISTANCE_SQR)

			if bOn then
				if !IsValid(light) then
					light = CreateLight(ply)
					lights[ply] = light
				end

				local angles = ply:EyeAngles()

				light:SetPos(GetLightOrigin(ply, angles))
				light:SetAngles(angles)

				-- it can fail when you're losing your mind, only you see that
				if ply == client then
					local sanity = ix.plugin.Get("maya_sanity")

					light:SetBrightness(LIGHT_BRIGHTNESS * (sanity and sanity:GetLampScale() or 1))
				end

				light:Update()
			elseif IsValid(light) then
				light:Remove()
				lights[ply] = nil
			end
		end

		-- Players who left
		for ply, light in pairs(lights) do
			if !IsValid(ply) then
				if IsValid(light) then
					light:Remove()
				end

				lights[ply] = nil
			end
		end
	end)
end

function ITEM:EquipFlashlightModule(client)
	self:SetData("equip", true)

	Create3DFlashlight(client)

	client:SendPlaySound("eternalis/items/equip.wav")
end

function ITEM:UnequipFlashlightModule(client)
	self:SetData("equip", false)

    Remove3DFlashlight(client)
end

ITEM:Hook("drop", function(item)
	if (item:GetData("equip")) then
		local character = ix.char.loaded[item.owner]
		local client = character and character:GetPlayer() or item:GetOwner()

		item.player = client
        item:UnequipFlashlightModule(client)
	end
end)

ITEM.functions.EquipUn = {
	name = "Unequip",
	tip = "equipTip",
	icon = "icon16/cross.png",
	OnRun = function(item)
		local character = ix.char.loaded[item.owner]
		local client = character and character:GetPlayer() or item:GetOwner()

		client:SendPlaySound("eternalis/items/equip.wav")
        item:UnequipFlashlightModule(client)
		return false
	end,
	OnCanRun = function(item)
		local client = item.player

		return !IsValid(item.entity) and IsValid(client) and item:GetData("equip") == true and
			hook.Run("CanPlayerUnequipItem", client, item) != false
	end
}

ITEM.functions.Equip = {
	name = "Equip",
	tip = "equipTip",
	icon = "icon16/tick.png",
	OnRun = function(item)
		local client = item.player
		local char = client:GetCharacter()
		local items = char:GetInventory():GetItems()

		for _, v in pairs(items) do
			if (v.uniqueID and v.uniqueID == "module_flashlight" and v.id != item.id and v.data.equip) then
                return false
			end
		end

		item:EquipFlashlightModule(client)
		return false
	end,
	OnCanRun = function(item)
		local client = item.player

		--if !client:IsReplika() then return false end -- TODO: Make a radio for gestalts

		local char = client:GetCharacter()
		local items = char:GetInventory():GetItems()

		for _, v in pairs(items) do
			if (v.uniqueID and v.uniqueID == "module_flashlight" and v.id != item.id and v.data.equip) then
                return false
			end
		end

		return !IsValid(item.entity) and IsValid(client) and item:GetData("equip") != true and
			hook.Run("CanPlayerEquipItem", client, item) != false
	end
}

function ITEM:CanTransfer(oldInventory, newInventory)
	if (newInventory and self:GetData("equip")) then
		return false
	end

	return true
end

function ITEM:OnRemoved()
	if (self.invID != 0 and self:GetData("equip")) then
		self.player = self:GetOwner()
		Remove3DFlashlight(self.player)
		self.player = nil
	end
end
