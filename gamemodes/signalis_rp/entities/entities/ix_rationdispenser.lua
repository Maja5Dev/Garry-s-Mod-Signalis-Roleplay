
AddCSLuaFile()

ENT.Type = "anim"
ENT.PrintName = "Ration Dispenser"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.PhysgunDisable = true
ENT.bNoPersist = true

-- The rations that can be stocked, one of the stocked ones is given out at random.
ENT.Rations = {
	["ration_c"] = true,
	["ration_s"] = true,
	["ration_f99"] = true,
	["ration_k4"] = true
}

ENT.Displays = {
	[1] = {"INSERT ID", color_white, true},
	[2] = {"CHECKING", Color(255, 200, 0)},
	[3] = {"DISPENSING", Color(0, 255, 0)},
	[4] = {"FREQ. LIMIT", Color(255, 0, 0)},
	[5] = {"WAIT", Color(255, 200, 0)},
	[6] = {"OFFLINE", Color(255, 0, 0), true},
	[7] = {"INSERT ID", Color(255, 0, 0)},
	[8] = {"PREPARING", Color(0, 255, 0)},
	[9] = {"EMPTY", Color(255, 0, 0)}
}

function ENT:SetupDataTables()
	self:NetworkVar("Int", 0, "Display")
	self:NetworkVar("Bool", 1, "Enabled")
end

if (SERVER) then
	function ENT:SpawnFunction(client, trace)
		local dispenser = ents.Create("ix_rationdispenser")

		dispenser:SetPos(trace.HitPos)
		dispenser:SetAngles(trace.HitNormal:Angle())
		dispenser:Spawn()
		dispenser:Activate()
		dispenser:SetEnabled(true)

		Schema:SaveRationDispensers()
		return dispenser
	end

	function ENT:Initialize()
		self:SetModel("models/props_junk/watermelon01.mdl")
		self:SetSolid(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:DrawShadow(false)
		self:SetUseType(SIMPLE_USE)
		self:SetDisplay(1)
		self:SetEnabled(true)

		self.dispenser = ents.Create("prop_dynamic")
		self.dispenser:SetModel("models/signalis_rp/ration_dispenser.mdl")
		self.dispenser:SetPos(self:GetPos())
		self.dispenser:SetAngles(self:GetAngles())
		self.dispenser:SetParent(self)
		self.dispenser:Spawn()
		self.dispenser:Activate()
		self:DeleteOnRemove(self.dispenser)

		self.dummy = ents.Create("prop_physics")
		self.dummy:SetModel("models/weapons/w_package.mdl")
		-- the closed drawer, which takes the ration out with it
		self.dummy:SetPos(self:LocalToWorld(Vector(6, 0, -18.5)))
		self.dummy:SetAngles(self:GetAngles())
		self.dummy:SetMoveType(MOVETYPE_NONE)
		self.dummy:SetNotSolid(true)
		self.dummy:SetNoDraw(true)
		-- it is shown and hidden here, the performance plugin should not do it too
		self.dummy:SetNW2Bool("ixNoCulling", true)
		self.dummy:SetParent(self.dispenser, 1)
		self.dummy:Spawn()
		self.dummy:Activate()
		self:DeleteOnRemove(self.dummy)

		local physics = self.dispenser:GetPhysicsObject()
		physics:EnableMotion(false)
		physics:Sleep()

		self.canUse = true
		self.nextUseTime = CurTime()
		self.stock = {}
	end

	-- Stock is kept as the amount of each ration, by item ID.
	function ENT:GetStock()
		return self.stock
	end

	function ENT:SetStock(stock)
		self.stock = stock or {}
	end

	function ENT:GetStockCount()
		local count = 0

		for _, amount in pairs(self.stock) do
			count = count + amount
		end

		return count
	end

	-- Takes a random ration out of the stock, the more there are of one the likelier it is.
	function ENT:TakeRandomRation()
		local count = self:GetStockCount()

		if (count < 1) then return end

		local pick = math.random(1, count)

		for uniqueID, amount in pairs(self.stock) do
			pick = pick - amount

			if (pick <= 0) then
				self.stock[uniqueID] = amount > 1 and amount - 1 or nil
				Schema:SaveRationDispensers()

				return uniqueID
			end
		end
	end

	-- Moves one ration from the player's inventory into the dispenser.
	function ENT:StockRation(client)
		for _, item in pairs(client:GetCharacter():GetInventory():GetItems()) do
			if (self.Rations[item.uniqueID]) then
				local uniqueID, name = item.uniqueID, item:GetName()

				if (item:Remove()) then
					self.stock[uniqueID] = (self.stock[uniqueID] or 0) + 1
					self:EmitSound("buttons/button4.wav", 60)
					client:NotifyLocalized("dispenserStocked", name, self:GetStockCount())

					Schema:SaveRationDispensers()
				end

				return
			end
		end

		client:NotifyLocalized("dispenserNoRations", self:GetStockCount())
	end

	function ENT:SpawnRation(uniqueID, callback, releaseDelay)
		releaseDelay = releaseDelay or 1.2

		local itemTable = ix.item.Get(uniqueID)

		self.dummy:SetModel(itemTable:GetModel())
		-- the origins of the rations are at different heights, this stands all of them on the drawer
		self.dummy:SetLocalPos(Vector(0, 0, -self.dummy:OBBMins().z))
		self.dummy:SetNoDraw(false)

		if (callback) then
			callback()
		end

		timer.Simple(releaseDelay, function()
			if (!IsValid(self)) then return end

			ix.item.Spawn(uniqueID, self.dummy:GetPos(), function(item, entity)
				if (IsValid(self)) then
					self.dummy:SetNoDraw(true)
				end
			end, self.dummy:GetAngles())

			-- display cooldown notice
			timer.Simple(releaseDelay, function()
				if (IsValid(self)) then
					self:SetDisplay(5)
				end
			end)

			-- make dispenser usable
			timer.Simple(releaseDelay + 4, function()
				if (IsValid(self)) then
					self.canUse = true
					self:SetDisplay(1)
				end
			end)
		end)
	end

	function ENT:StartDispense()
		local uniqueID = self:TakeRandomRation()

		if (!uniqueID) then
			self:DisplayError(9)
			return false
		end

		self:SetDisplay(3)
		self:SpawnRation(uniqueID, function()
			self.dispenser:Fire("SetAnimation", "dispense_package")
			self:EmitSound("ambient/machines/combine_terminal_idle4.wav")
		end)

		return true
	end

	function ENT:DisplayError(id, length)
		id = id or 6
		length = length or 2

		self:SetDisplay(id)
		self:EmitSound("buttons/combine_button_locked.wav")
		self.canUse = false

		timer.Simple(length, function()
			if (!IsValid(self)) then return end

			self:SetDisplay(1)
			self.canUse = true
		end)
	end

	function ENT:Use(client)
		if (self.nextUseTime > CurTime() or !client:GetCharacter()) then
			return
		end

		-- sprint + use stocks a ration, walk + use lets staff switch the dispenser on or off
		if (client:KeyDown(IN_SPEED)) then
			self.nextUseTime = CurTime() + 0.5
			self:StockRation(client)
			return
		elseif (client:KeyDown(IN_WALK) and client:IsStaff()) then
			self:SetEnabled(!self:GetEnabled())
			self:EmitSound(self:GetEnabled() and "buttons/combine_button1.wav" or "buttons/combine_button2.wav")

			Schema:SaveRationDispensers()
			self.nextUseTime = CurTime() + 2
			return
		end

		if (!self.canUse) then
			return
		end

		if (client:Team() == FACTION_GESTALT or client:Team() == FACTION_REPLIKA) then
			if (!self:GetEnabled()) then
				self:DisplayError(6)
				return
			end

			local card = client:GetCharacter():GetInventory():HasItemOfBase("base_id_cards")

			if (!card) then
				self:DisplayError(7)
				return
			end

			if (self:GetStockCount() < 1) then
				self:DisplayError(9)
				return
			end

			-- display checking message
			self.canUse = false
			self:SetDisplay(2)
			self:EmitSound("ambient/machines/combine_terminal_idle2.wav")

			-- check card ration time and dispense if allowed
			timer.Simple(math.Rand(1.8, 2.2), function()
				if (!IsValid(self)) then return end

				local lastRationTime = card:GetData("nextRationTime", 0)

				if (lastRationTime < os.time()) then
					-- taken right away, or the same card would work in another dispenser until this one is done
					card:SetData("nextRationTime", os.time() + ix.config.Get("rationInterval", 1))

					self:SetDisplay(8)
					self:EmitSound("ambient/machines/combine_terminal_idle3.wav")

					timer.Simple(10.2, function()
						if (!IsValid(self) or !self:StartDispense()) then
							card:SetData("nextRationTime", lastRationTime)
						end
					end)
				else
					self:DisplayError(4)
				end
			end)
		end
	end

	function ENT:OnRemove()
		if (!ix.shuttingDown) then
			Schema:SaveRationDispensers()
		end
	end
else
	surface.CreateFont("ixRationDispenser", {
		font = "Default",
		size = 32,
		antialias = false
	})

	function ENT:Draw()
		local position, angles = self:GetPos(), self:GetAngles()
		local display = self:GetEnabled() and self.Displays[self:GetDisplay()] or self.Displays[6]

		angles:RotateAroundAxis(angles:Forward(), 90)
		angles:RotateAroundAxis(angles:Right(), 270)

		cam.Start3D2D(position + self:GetForward() * 13.1 + self:GetRight() * 8.5 + self:GetUp() * 12, angles, 0.1)
			render.PushFilterMin(TEXFILTER.NONE)
			render.PushFilterMag(TEXFILTER.NONE)

			surface.SetDrawColor(color_black)
			surface.DrawRect(10, 16, 153, 40)

			surface.SetDrawColor(60, 60, 60)
			surface.DrawOutlinedRect(9, 16, 155, 40)

			local alpha = display[3] and 255 or math.abs(math.cos(RealTime() * 2) * 255)
			local color = ColorAlpha(display[2], alpha)

			draw.SimpleText(display[1], "ixRationDispenser", 86, 36, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			render.PopFilterMin()
			render.PopFilterMag()
		cam.End3D2D()
	end
end
