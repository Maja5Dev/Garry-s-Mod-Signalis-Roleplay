local PLUGIN = PLUGIN

PLUGIN.name = "Jobs system"
PLUGIN.author = "Maya"
PLUGIN.description = "Jobs and their equipment"
PLUGIN.license = [[meow]]

-- ix.util.Include sends sh_ and cl_ files to clients, which a plain include() doesn't.
ix.util.Include("sh_config.lua")
ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")

ix.config.Add("JobsSystemEnabled", true, "Whether or to enable the Jobs System", nil, {
	category = "Jobs System"
})

ix.lang.AddTable("english", {
	cmdAssignJob = "Assign someone a job.",
	cmdUnassignJob = "Unassign someone a job.",
	cmdJobList = "List every job and its ID.",
	cmdJobStatusError = "You do not have permission to change jobs.",
	jobsDisabled = "The jobs system is disabled.",
	jobNotFound = "There is no job called '%s'. Use /JobList to see them.",
	jobAssigned = "%s is now a %s.",
	jobAssignedYou = "You have been assigned the job of %s.",
	jobUnassigned = "%s no longer has a job.",
	jobUnassignedYou = "You have been relieved of your job.",
	jobAlreadyHas = "%s is already a %s.",
	jobNone = "%s does not have a job.",
	jobDepartment = "Department",
	jobTitle = "Job"
})

-- A character only stores the job's ID, the rest comes from SH_DEPARTMENTS. Not local, so every client can show it on
-- the scoreboard.
ix.char.RegisterVar("job", {
	field = "job",
	fieldType = ix.type.string,
	default = "",
	bNoDisplay = true
})

-- Job IDs are unique across departments, so they can be looked up directly.
PLUGIN.jobs = {}

for departmentID, department in pairs(SH_DEPARTMENTS) do
	department.uniqueID = departmentID
	department.name = department.name or departmentID:gsub("_", " "):gsub("(%a)(%a*)", function(first, rest)
		return first:upper() .. rest
	end)

	for jobID, job in pairs(department.jobs) do
		job.uniqueID = jobID
		job.department = departmentID
		PLUGIN.jobs[jobID] = job
	end
end

-- Accepts a job ID, title or short title, ignoring case.
function PLUGIN:FindJob(text)
	text = text:lower()

	if (self.jobs[text]) then
		return self.jobs[text]
	end

	for _, job in pairs(self.jobs) do
		if (job.title:lower() == text or (job.title_short and job.title_short:lower() == text)) then
			return job
		end
	end
end

function PLUGIN:GetJob(character)
	return self.jobs[character:GetJob()]
end

function PLUGIN:GetJobTitle(character, bShort)
	local job = self:GetJob(character)

	if (!job) then return end

	return bShort and job.title_short or job.title
end

-- Staff can manage any job. A department's manager can hand out and take away the other jobs of their department.
function PLUGIN:CanManageJob(client, job)
	if (client:IsStaff()) then
		return true
	end

	local character = client:GetCharacter()
	local ownJob = character and self:GetJob(character)

	return ownJob != nil and ownJob.manager_of_department and !job.manager_of_department
		and ownJob.department == job.department
end

ix.command.Add("AssignJob", {
	description = "@cmdAssignJob",
	arguments = {
		ix.type.character,
		ix.type.text
	},
	argumentNames = {"character", "job"},
	suggestions = {
		[2] = function(command, client)
			local result = {}

			for jobID, job in pairs(PLUGIN.jobs) do
				if (PLUGIN:CanManageJob(client, job)) then
					result[#result + 1] = {
						text = job.title,
						value = jobID,
						description = SH_DEPARTMENTS[job.department].name
					}
				end
			end

			return result
		end
	},
	OnRun = function(self, client, target, jobName)
		if (!ix.config.Get("JobsSystemEnabled", true)) then
			return "@jobsDisabled"
		end

		local job = PLUGIN:FindJob(jobName)

		if (!job) then
			return "@jobNotFound", jobName
		end

		if (!PLUGIN:CanManageJob(client, job)) then
			return "@cmdJobStatusError"
		end

		if (target:GetJob() == job.uniqueID) then
			return "@jobAlreadyHas", target:GetName(), job.title
		end

		PLUGIN:AssignJob(target, job.uniqueID, client)

		return "@jobAssigned", target:GetName(), job.title
	end
})

ix.command.Add("UnassignJob", {
	description = "@cmdUnassignJob",
	arguments = ix.type.character,
	OnRun = function(self, client, target)
		if (!ix.config.Get("JobsSystemEnabled", true)) then
			return "@jobsDisabled"
		end

		local job = PLUGIN:GetJob(target)

		if (!job) then
			return "@jobNone", target:GetName()
		end

		if (!PLUGIN:CanManageJob(client, job)) then
			return "@cmdJobStatusError"
		end

		PLUGIN:UnassignJob(target, client)

		return "@jobUnassigned", target:GetName()
	end
})

ix.command.Add("JobList", {
	description = "@cmdJobList",
	OnRun = function(self, client)
		for _, department in SortedPairsByMemberValue(SH_DEPARTMENTS, "name") do
			client:ChatPrint(department.name .. ":")

			for jobID, job in SortedPairsByMemberValue(department.jobs, "importance") do
				client:ChatPrint("    " .. job.title .. " (" .. jobID .. ")")
			end
		end
	end
})


-- Every folder in departments/ is a plugin of its own, with its own items, entities, hooks and saved data. It can't be
-- called plugins/, Helix would load that before this file and then lose track of which plugin it was loading. This has to
-- stay at the end, since the PLUGIN global is gone afterwards.
ix.plugin.LoadFromDir(PLUGIN.folder .. "/departments")
