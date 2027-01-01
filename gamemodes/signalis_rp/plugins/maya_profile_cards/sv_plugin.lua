local PLUGIN = PLUGIN

util.AddNetworkString("ixProfileCard")
util.AddNetworkString("ixProfileMeet")

local REQUEST_DELAY = 0.5

-- "Isa 'Nickname' Itou" is "ITOU, ISA" in a file, the names of Replikas stay as they are
local function GetFileName(name, bReplika)
	name = name:gsub("%s+'[^']*'", "")

	local first, last = name:match("^(.-)%s+(%S+)$")

	if (bReplika or !first) then
		return name:utf8upper()
	end

	return (last .. ", " .. first):utf8upper()
end

-- The Personenkennzahl, ITIS-V-01234 for Isa Itou. Replikas have their type in front
local function GetNumber(name, class, cid)
	local prefix = class and class.shortName

	if (!prefix) then
		local first, last = name:gsub("%s+'[^']*'", ""):match("^(%S+)%s+.-(%S+)$")

		prefix = ((last or name):utf8sub(1, 2) .. (first or ""):utf8sub(1, 2)):utf8upper()
	end

	return prefix .. "-V-" .. (cid or "?????")
end

-- info is from a loaded character or the database: name, faction, class, job, model and data
function PLUGIN:CreateFile(info)
	local class = ix.class.GetClass(info.class)
	local faction = ix.faction.teams[info.faction]
	local job = ix.config.Get("JobsSystemEnabled", true) and ix.plugin.Get("maya_jobs_system").jobs[info.job or ""]
	local bReplika = info.class:lower():find("replika", 1, true) != nil

	return {
		name = GetFileName(info.name, bReplika),
		number = GetNumber(info.name, class, info.data.cid),
		type = class and class.name or faction and faction.name or "?",
		department = job and SH_DEPARTMENTS[job.department].name or nil,
		job = job and job.title or nil,
		bReplika = bReplika,
		model = info.model,
		skin = tonumber(info.data.skin) or 0,
		groups = info.data.groups
	}
end

function PLUGIN:GetFile(character)
	return self:CreateFile({
		name = character:GetName(),
		faction = character.vars.faction,
		class = character.vars.class or "",
		job = character:GetJob(),
		model = character:GetModel(),
		data = character:GetData()
	})
end

-- Finds who a card belongs to, the callback gets nothing if there is nobody with that name. Older cards have no ID
function PLUGIN:FindFile(id, name, callback)
	for charID, character in pairs(ix.char.loaded) do
		if (charID == id or (!id and character:GetName() == name)) then
			callback(self:GetFile(character))
			return
		end
	end

	local query = mysql:Select("ix_characters")
		query:Select("name")
		query:Select("faction")
		query:Select("class")
		query:Select("job")
		query:Select("model")
		query:Select("data")
		query:Where("schema", Schema.folder)

		if (id) then
			query:Where("id", id)
		else
			query:Where("name", name)
		end

		query:Limit(1)
		query:Callback(function(result)
			local info = istable(result) and result[1]

			if (!info) then
				callback()
				return
			end

			info.class = info.class or ""
			info.data = util.JSONToTable(info.data or "") or {}

			callback(self:CreateFile(info))
		end)
	query:Execute()
end

-- bMeeting is for cards that weren't asked for
function PLUGIN:SendFile(client, file, bMeeting)
	net.Start("ixProfileCard")
		net.WriteBool(bMeeting)
		net.WriteTable(file)
	net.Send(client)
end

-- The name is the one on the card, it isn't always the one in the file
function PLUGIN:SendCard(client, item)
	if ((client.ixNextProfile or 0) > CurTime()) then return false end

	client.ixNextProfile = CurTime() + REQUEST_DELAY

	local name = item:GetData("name", "nobody")

	self:FindFile(tonumber(item:GetData("charId")), name, function(file)
		if (!IsValid(client)) then return end

		if (file) then
			file.name = GetFileName(name, file.bReplika)
		end

		self:SendFile(client, file or {name = GetFileName(name), bMissing = true}, false)
	end)

	return true
end

function PLUGIN:ShowCard(client, item)
	local target = client:GetEyeTraceNoCursor().Entity

	if (!IsValid(target) or !target:IsPlayer() or !target:GetCharacter() or
		target:GetPos():DistToSqr(client:GetPos()) > self.showDistance * self.showDistance) then
		client:NotifyLocalized("profileNobody")
		return
	end

	if (self:SendCard(target, item)) then
		client:NotifyLocalized("profileShown")
	end
end

-- Shows who someone is, only the first time
function PLUGIN:Meet(client, character)
	if (!ix.config.Get("profileCardsEnabled", true)) then return end

	local own = client:GetCharacter()
	local met = own:GetData("profilesMet", {})
	local id = "c" .. character:GetID() -- numbers would become something else when they are saved

	if (own == character or met[id]) then return end

	met[id] = true
	own:SetData("profilesMet", met, true)

	self:SendFile(client, self:GetFile(character), true)
end

-- Someone told others who they are, the hook doesn't say who heard it
function PLUGIN:CharacterRecognized(client, id)
	local character = ix.char.loaded[id]
	local class = ix.chat.classes.y

	for _, other in player.Iterator() do
		local known = other != client and other:GetCharacter() and other:GetCharacter():GetData("rgn", "")

		if (known and known:find("," .. id .. ",", 1, true) and class:CanHear(client, other)) then
			self:Meet(other, character)
		end
	end
end

-- Everyone recognizes Replikas, so they are met by looking at them
net.Receive("ixProfileMeet", function(_, client)
	local target = net.ReadEntity()

	if ((client.ixNextMeet or 0) > CurTime()) then return end

	client.ixNextMeet = CurTime() + REQUEST_DELAY

	local character = client:GetCharacter()

	if (!character or !client:Alive() or !IsValid(target) or !target:IsPlayer() or !target:GetCharacter() or
		target:GetPos():DistToSqr(client:GetPos()) > PLUGIN.meetDistance * PLUGIN.meetDistance * 1.5 or
		!character:DoesRecognize(target:GetCharacter())) then
		return
	end

	PLUGIN:Meet(client, target:GetCharacter())
end)
