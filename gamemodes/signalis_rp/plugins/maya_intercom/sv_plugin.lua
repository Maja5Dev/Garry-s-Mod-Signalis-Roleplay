local PLUGIN = PLUGIN

util.AddNetworkString("ixIntercom")

local DENIED_SOUND = "eternalis/ui/denied_01.wav"
local TALK_SOUND = "buttons/button14.wav"

ix.log.AddType("intercom", function(client, text)
	return string.format("%s announced over the intercom: %s", client:Name(), text)
end)

function PLUGIN:CanUseIntercom(client, intercom)
	if (!IsValid(intercom) or intercom:GetClass() != "ix_intercom" or !client:GetCharacter() or !client:Alive()
		or client:IsRestricted()) then
		return false
	end

	if (client:EyePos():DistToSqr(intercom:WorldSpaceCenter()) > self.useDistance ^ 2) then
		client:NotifyLocalized("intercomTooFar")
		return false
	end

	if (!self:HasPower(intercom)) then
		client:NotifyLocalized("intercomNoPower")
		intercom:EmitSound(DENIED_SOUND, 60)
		return false
	end

	-- all of them are on the same line
	local left = (self.nextAnnouncement or 0) - CurTime()

	if (left > 0) then
		client:NotifyLocalized("intercomWait", math.ceil(left))
		intercom:EmitSound(DENIED_SOUND, 60)
		return false
	end

	return true
end

function PLUGIN:OpenIntercom(client, intercom)
	if (!self:CanUseIntercom(client, intercom)) then return end

	net.Start("ixIntercom")
		net.WriteEntity(intercom)
	net.Send(client)
end

net.Receive("ixIntercom", function(_, client)
	local intercom = net.ReadEntity()
	local text = utf8.force(net.ReadString()):utf8sub(1, PLUGIN.maxLength)

	if (!text:find("%S") or !PLUGIN:CanUseIntercom(client, intercom)) then return end

	text = ix.chat.Send(client, "intercom", text)

	if (text) then
		PLUGIN.nextAnnouncement = CurTime() + ix.config.Get("intercomCooldown", 10)
		intercom:EmitSound(TALK_SOUND, 60)
		ix.log.Add(client, "intercom", text)
	end
end)

function PLUGIN:SaveIntercoms()
	-- Before the saved ones are loaded, or once the map is shutting down, this could overwrite them with nothing
	if (!self.bLoaded or ix.shuttingDown) then return end

	local data = {}

	for _, intercom in ipairs(ents.FindByClass("ix_intercom")) do
		data[#data + 1] = {
			pos = intercom:GetPos(),
			angles = intercom:GetAngles()
		}
	end

	self:SetData(data)
end

function PLUGIN:SaveData()
	self:SaveIntercoms()
end

function PLUGIN:LoadData()
	for _, info in ipairs(self:GetData({})) do
		local intercom = ents.Create("ix_intercom")

		if (!IsValid(intercom)) then continue end

		intercom:SetPos(info.pos)
		intercom:SetAngles(info.angles)
		intercom:Spawn()
	end

	self.bLoaded = true
end
