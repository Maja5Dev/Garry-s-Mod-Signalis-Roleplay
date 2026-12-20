local PLUGIN = PLUGIN

ix.log.AddType("jobAssign", function(client, target, title)
	return string.format("%s assigned %s the job of %s.", client:Name(), target, title)
end)

ix.log.AddType("jobUnassign", function(client, target, title)
	return string.format("%s removed %s from the job of %s.", client:Name(), target, title)
end)

-- The job is a character var, so setting it saves it with the character and networks it to everyone.
-- Other plugins (like wages) can react through the CharacterJobChanged hook.
function PLUGIN:AssignJob(character, jobID, client)
	local oldJobID = character:GetJob()
	local job = self.jobs[jobID]

	character:SetJob(jobID)
	hook.Run("CharacterJobChanged", character, oldJobID, jobID)

	if (IsValid(client)) then
		ix.log.Add(client, "jobAssign", character:GetName(), job.title)
	end

	local target = character:GetPlayer()

	if (IsValid(target)) then
		target:NotifyLocalized("jobAssignedYou", job.title)
	end
end

function PLUGIN:UnassignJob(character, client)
	local oldJob = self:GetJob(character)

	character:SetJob("")
	hook.Run("CharacterJobChanged", character, oldJob and oldJob.uniqueID or "", "")

	if (IsValid(client) and oldJob) then
		ix.log.Add(client, "jobUnassign", character:GetName(), oldJob.title)
	end

	local target = character:GetPlayer()

	if (IsValid(target)) then
		target:NotifyLocalized("jobUnassignedYou")
	end
end

-- Jobs that were removed from the config would otherwise stay on characters forever.
function PLUGIN:CharacterLoaded(character)
	local jobID = character:GetJob()

	if (jobID != "" and !self.jobs[jobID]) then
		character:SetJob("")
	end
end
