local PLUGIN = PLUGIN

util.AddNetworkString("ixInspectionOpen")
util.AddNetworkString("ixInspectionAsk")
util.AddNetworkString("ixInspectionQuestion")
util.AddNetworkString("ixInspectionAnswer")
util.AddNetworkString("ixInspectionResult")
util.AddNetworkString("ixInspectionReport")

local NO_ANSWER = "(no answer)"
local REFUSED = "(refused to answer)"
local ANSWERS_PER_PAGE = 3

local glitches = {"#", "%", "/", "?", "=", "_", "x"}

-- the option on a Replika's entity menu, see cl_inspection.lua
function PLUGIN:OnPlayerOptionSelected(target, client, option)
	if option == "Inspect Persona" then
		self:StartInspection(client, target)
	end
end

function PLUGIN:StartInspection(client, target)
	if !self:CanInspect(client, target) then
		client:NotifyLocalized("inspectionCant")
		return
	end

	-- two Protektors asking at once would mix up the answers
	for _, other in ipairs(player.GetAll()) do
		local inspection = other.ixInspection

		if other != client and inspection and inspection.target == target and inspection.last > CurTime() - 60 then
			client:NotifyLocalized("inspectionBusy")
			return
		end
	end

	local pool, picked = {}, {}

	for i = 1, #self.questions do
		pool[i] = i
	end

	for i = 1, math.min(self.inspectionQuestions, #pool) do
		picked[i] = table.remove(pool, math.random(#pool))
	end

	client.ixInspection = {
		target = target,
		character = target:GetCharacter(),
		name = target:Name(),
		questions = picked,
		answers = {},
		last = CurTime()
	}

	net.Start("ixInspectionOpen")
		net.WriteEntity(target)
		net.WriteTable(picked)
	net.Send(client)
end

-- the chance of each letter to be lost
function PLUGIN:GarbleAnswer(text, chance)
	return (text:gsub("%S", function(letter)
		return math.random() < chance and glitches[math.random(#glitches)] or letter
	end))
end

local function finishQuestion(client, answer)
	local inspection = client.ixInspection
	local pending = inspection and inspection.pending
	if !pending then return end

	local time = math.Round(CurTime() - pending.start, 1)

	inspection.pending = nil
	inspection.last = CurTime()
	table.insert(inspection.answers, {question = pending.question, answer = answer, time = time})

	net.Start("ixInspectionResult")
		net.WriteUInt(pending.question, 8)
		net.WriteString(answer)
		net.WriteFloat(time)
	net.Send(client)
end

-- still the same person, and still there
local function isValidInspection(client)
	local inspection = client.ixInspection

	return inspection != nil and PLUGIN:CanInspect(client, inspection.target)
		and inspection.target:GetCharacter() == inspection.character
end

net.Receive("ixInspectionAsk", function(len, client)
	local id = net.ReadUInt(8)
	local inspection = client.ixInspection

	if !inspection or inspection.pending or !table.HasValue(inspection.questions, id) then return end

	if !isValidInspection(client) then
		client:NotifyLocalized("inspectionTooFar")
		return
	end

	for _, v in ipairs(inspection.answers) do
		if v.question == id then return end
	end

	local target = inspection.target
	local options = {}

	for i, text in ipairs(PLUGIN.questions[id][2]) do
		table.insert(options, math.random(#options + 1), text:format(i == 1 and inspection.name or nil))
	end

	inspection.pending = {question = id, options = options, start = CurTime()}

	local chance = target:GetPersonaDegradation() / 100 * 0.8
	local shown = {}

	for i, text in ipairs(options) do
		shown[i] = PLUGIN:GarbleAnswer(text, chance)
	end

	net.Start("ixInspectionQuestion")
		net.WriteEntity(client)
		net.WriteUInt(id, 8)
		net.WriteTable(shown)
	net.Send(target)

	local pending = inspection.pending

	timer.Simple(PLUGIN.inspectionTime + 1, function()
		if IsValid(client) and client.ixInspection == inspection and inspection.pending == pending then
			finishQuestion(client, NO_ANSWER)
		end
	end)
end)

-- 0 is refusing
net.Receive("ixInspectionAnswer", function(len, client)
	local inspector = net.ReadEntity()
	local index = net.ReadUInt(4)

	if !IsValid(inspector) or !inspector:IsPlayer() then return end

	local inspection = inspector.ixInspection
	if !inspection or inspection.target != client or !inspection.pending then return end

	finishQuestion(inspector, index == 0 and REFUSED or inspection.pending.options[index] or NO_ANSWER)
end)

-- the pages of the report, everything in it is what the Protektor saw
function PLUGIN:GetReportPages(client, inspection, verdict, note)
	local english = ix.lang.stored.english
	local pages = {string.format("PERSONA INSPECTION REPORT\n\nUnit: %s\nInspected by: %s\nDate: %s\n\nVerdict: %s\n\nRemarks: %s",
		inspection.name, client:Name(), Schema:GetSignalisDate(), english["personaVerdict" .. verdict], note != "" and note or "none")}

	local lines = {}

	for i, v in ipairs(inspection.answers) do
		lines[#lines + 1] = string.format("Q: %s\nA: %s\nTime: %s s", self.questions[v.question][1], v.answer, v.time)

		if #lines == ANSWERS_PER_PAGE or i == #inspection.answers then
			pages[#pages + 1] = table.concat(lines, "\n\n")
			lines = {}
		end
	end

	return pages
end

net.Receive("ixInspectionReport", function(len, client)
	local verdict = net.ReadUInt(4)
	local note = string.Trim(net.ReadString()):utf8sub(1, PLUGIN.inspectionNoteLength)
	local inspection = client.ixInspection
	local character = client:GetCharacter()

	-- walking away to write it down is fine, but something has to have been asked
	if !inspection or !character or !client:Alive() or !PLUGIN.verdicts[verdict] or #inspection.answers == 0 then return end

	client.ixInspection = nil

	-- without an owner anyone can pick it up, and only staff can change what it says
	local data = {
		title = "Report: " .. inspection.name:utf8sub(1, 24),
		pages = PLUGIN:GetReportPages(client, inspection, verdict, note)
	}

	if !character:GetInventory():Add("persona_report", 1, data) then
		ix.item.Spawn("persona_report", client:GetPos() + Vector(0, 0, 16), nil, nil, data)
	end

	client:NotifyLocalized("inspectionFiled")
	ix.log.Add(client, "personaReport", inspection.name, PLUGIN.verdicts[verdict])
end)

ix.log.AddType("personaReport", function(client, name, verdict)
	return string.format("%s filed a persona inspection report on %s (%s).", client:Name(), name, verdict)
end, FLAG_NORMAL)

function PLUGIN:PlayerDisconnected(client)
	client.ixInspection = nil
end
