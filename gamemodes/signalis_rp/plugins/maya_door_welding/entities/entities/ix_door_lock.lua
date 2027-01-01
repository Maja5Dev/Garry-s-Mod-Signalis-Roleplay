ENT.Type = "anim"
ENT.PrintName = "Door Lock"
ENT.Category = "Helix"
ENT.Spawnable = false -- it has to be on a door, the item does that
ENT.DisableDuplicator = true
ENT.bNoPersist = true -- the plugin saves it itself

function ENT:SetupDataTables()
	self:NetworkVar("Bool", 0, "Locked")
	self:NetworkVar("Int", 0, "LockID")
	self:NetworkVar("Float", 0, "Damage") -- 1 is destroyed
end

-- what's left of it, for the bar of the welder
function ENT:GetProgress()
	return 1 - self:GetDamage()
end

if (SERVER) then
	function ENT:Initialize()
		self:SetModel("models/signalis_rp/door_lock.mdl")
		-- it moves with the door, so it has no physics and doesn't push anyone around
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_OBB)
		self:SetCollisionBounds(self:GetModelBounds())
		self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
		self:SetUseType(SIMPLE_USE)
	end

	function ENT:Toggle(client)
		if ((self.nextToggle or 0) > CurTime()) then return end

		local plugin = ix.plugin.Get("maya_door_welding")

		if (!self:GetLocked() and !plugin:IsClosed(self.ixDoors)) then
			client:NotifyLocalized("weldNotClosed")
			return
		end

		self.nextToggle = CurTime() + 1
		self:SetLocked(!self:GetLocked())
		self:EmitSound("eternalis/environment/mechanics/padlock/" .. (self:GetLocked() and "lock" or "unlock") .. ".wav", 65)

		for _, door in ipairs(self.ixDoors) do
			plugin:UpdateDoor(door)
		end

		plugin:SaveDoors()
	end

	function ENT:CanUse(client)
		if (!client:Alive() or client:IsRestricted() or !client:GetCharacter()) then return false end

		if (!ix.plugin.Get("maya_door_welding"):FindKey(client, self:GetLockID())) then
			self:EmitSound("doors/door_locked2.wav", 60)
			client:NotifyLocalized("doorLockNoKey")
			return false
		end

		return true
	end

	function ENT:OnSelectLock(client)
		if (!self:GetLocked() and self:CanUse(client)) then
			self:Toggle(client)
		end
	end

	function ENT:OnSelectUnlock(client)
		if (self:GetLocked() and self:CanUse(client)) then
			self:Toggle(client)
		end
	end

	function ENT:OnSelectTakeoff(client)
		-- the item was already given if it's used twice before it's gone
		if (!self:IsMarkedForDeletion() and self:CanUse(client)) then
			ix.plugin.Get("maya_door_welding"):TakeLock(client, self)
		end
	end

	-- without a key, see maya_lockpicking
	function ENT:OnSelectPicklock(client)
		local lockpicking = ix.plugin.Get("maya_lockpicking")

		if (lockpicking) then
			lockpicking:StartPicking(client, self)
		end
	end

	-- anything else the client sends
	function ENT:OnOptionSelected()
	end

	function ENT:Cut(client, amount)
		self:SetDamage(math.min(self:GetDamage() + amount, 1))

		if (self:GetDamage() < 1 or self:IsMarkedForDeletion()) then return end

		local effect = EffectData()
		effect:SetOrigin(self:WorldSpaceCenter())
		effect:SetNormal(self:GetForward())
		util.Effect("ManhackSparks", effect, true, true)

		self.ixDoors[1]:EmitSound("physics/metal/metal_box_break1.wav", 75)
		ix.log.Add(client, "doorLockCut", self:GetLockID())
		self:Remove()
	end

	function ENT:OnDoorBlasted()
		self:Remove()
	end

	function ENT:OnRemove()
		ix.plugin.Get("maya_door_welding"):Detach(self, "ixLock")
	end

	return
end

ENT.PopulateEntityInfo = true

local GLOW = Material("sprites/light_glow02_add")
local LIGHT_POSITION = Vector(3, 0, 2.65)
local DRAW_DISTANCE = 768 * 768
local RED, GREEN = Color(255, 40, 30), Color(60, 255, 90)

function ENT:Draw()
	self:DrawModel()

	local position = self:LocalToWorld(LIGHT_POSITION)
	local direction = EyePos() - position

	-- not through the door
	if (direction:LengthSqr() > DRAW_DISTANCE or direction:Dot(self:GetForward()) < 0) then return end

	render.SetMaterial(GLOW)
	render.DrawSprite(position, 5, 5, self:GetLocked() and RED or GREEN)
end

function ENT:GetEntityMenu(client)
	local options = {}
	options[self:GetLocked() and "Unlock" or "Lock"] = true

	if (ix.plugin.Get("maya_door_welding"):FindKey(client, self:GetLockID())) then
		options["Take off"] = true
	else
		local lockpicking = ix.plugin.Get("maya_lockpicking")

		if (lockpicking and lockpicking:CanPick(client, self)) then
			options["Pick lock"] = true
		end
	end

	return options
end

function ENT:OnPopulateEntityInfo(tooltip)
	local name = tooltip:AddRow("name")
	name:SetImportant()
	name:SetText(L("doorLock"))
	name:SizeToContents()

	local description = tooltip:AddRow("description")
	description:SetText(L("doorLockDesc"))
	description:SizeToContents()

	local number = tooltip:AddRow("number")
	number:SetText(L("doorLockNumber", self:GetLockID()))
	number:SizeToContents()

	local status = tooltip:AddRow("status")
	status:SetText(L(self:GetLocked() and "doorLockStatusLocked" or "doorLockStatusOpen"))
	status:SizeToContents()
end
