local PLUGIN = PLUGIN

PLUGIN.name = "Wages"
PLUGIN.author = "Maya (Kanade)"
PLUGIN.description = "Payroll terminals that pay rationmarks for the job a character holds, based on Haven's Wages."

-- How far from a management terminal someone can be to have their wage set.
PLUGIN.personnelRadius = 512

-- The daily wage of a job by its importance, a job can set its own with `wage = ...` in the jobs config.
-- The JI_ globals come from jobs_system, which Helix loads before this plugin since plugins load alphabetically.
PLUGIN.defaultWages = {
	[JI_HEAD] = 30,
	[JI_SENIOR] = 25,
	[JI_SENIOR_WORKER] = 20,
	[JI_REGULAR_WORKER] = 15,
	[JI_APPRENTICE] = 10
}

CAMI.RegisterPrivilege({
	Name = "Manage Wages",
	MinAccess = "admin"
})

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")

ix.lang.AddTable("english", {
	cmdSetWage = "Set a character's daily wage and pay period. Leave the wage out to go back to their job's wage.",
	cmdWageCooldownReset = "Let a character collect their next paycheck right away.",

	wageTerminal = "Payroll Terminal",
	wageTerminalDesc = "Collect your rationmark paycheck here.",
	wagePersonnelTerminal = "Payroll Management Terminal",
	wagePersonnelTerminalDesc = "Department managers set the wages of their workers here.",

	wageNoJob = "You are not employed, so there is no paycheck for you.",
	wageNoIDCard = "The terminal asks for your identification card.",
	wageTooFar = "You are too far from the terminal.",
	wageCooldown = "Your next paycheck is available in %s.",
	wageNothing = "There is nothing to collect.",
	wageCollected = "You collected %s. Your next paycheck is available in %s.",
	wageNotManager = "Only department managers can use this terminal.",
	wageCannotManage = "You cannot change %s's wage.",
	wageInvalid = "Those payroll values are not valid.",
	wageTooHigh = "A daily wage or bonus cannot be more than %s.",
	wageUpdated = "You have updated %s's payroll.",
	wageCooldownWasReset = "You have reset %s's paycheck cooldown.",
	wageCooldownWasResetYou = "Your paycheck cooldown was reset by an administrator.",

	wageJob = "Job: %s",
	wageDaily = "Daily wage: %s",
	wagePeriod = "Paid every %s day(s)",
	wageBase = "Base pay: %s",
	wageDiligence = "Diligence bonus: +%s%%",
	wageOneTime = "One-time bonus: %s",
	wageTotal = "Total: %s",
	wageReady = "Your paycheck is ready.",
	wageNextIn = "Next paycheck in %s.",
	wageCollect = "Collect Paycheck",
	wageUnavailable = "Unavailable",

	wageNobodyNearby = "There is nobody nearby whose wage you can change.",
	wageColName = "Name",
	wageColJob = "Job",
	wageColWage = "Wage/day",
	wageColPeriod = "Every (days)",
	wageFieldWage = "Daily wage (leave blank for the job's %s)",
	wageFieldPeriod = "Pay period in days, 0.5 is twice a day",
	wageFieldBonus = "One-time bonus on their next paycheck",
	wageSave = "Save Payroll",
	wageSelect = "Select someone first."
})

ix.config.Add("wageDefaultPayRate", 1, "How many days apart paychecks are, unless a manager changes it.", nil, {
	data = {min = 0.1, max = 30, decimals = 1},
	category = "Wages"
})

ix.config.Add("wageMaxBonusInterval", 12, "Pay periods of this many hours or less get the full diligence bonus.", nil, {
	data = {min = 1, max = 168},
	category = "Wages"
})

ix.config.Add("wageNoBonusInterval", 7, "Pay periods of this many days or more get no diligence bonus.", nil, {
	data = {min = 1, max = 30},
	category = "Wages"
})

ix.config.Add("wageMaxBonusPercent", 20, "The diligence bonus, in percent, for the shortest pay periods.", nil, {
	data = {min = 0, max = 100},
	category = "Wages"
})

ix.config.Add("wageMaxDaily", 100, "The highest daily wage or one-time bonus a manager can set at a terminal.", nil, {
	data = {min = 1, max = 1000},
	category = "Wages"
})

ix.config.Add("wageRequireIDCard", true, "Whether characters need their own ID card on them to collect a paycheck.", nil, {
	category = "Wages"
})

ix.config.Add("wageTerminalModel", "models/pult/sig_pult.mdl", "The model of newly spawned payroll terminals.", nil, {
	category = "Wages"
})

ix.config.Add("wagePersonnelTerminalModel", "models/pult/sig_bigpult.mdl", "The model of newly spawned payroll management terminals.", nil, {
	category = "Wages"
})

ix.command.Add("SetWage", {
	description = "@cmdSetWage",
	arguments = {
		ix.type.character,
		bit.bor(ix.type.number, ix.type.optional),
		bit.bor(ix.type.number, ix.type.optional)
	},
    privilege = "Manage Wages",
	argumentNames = {"character", "daily wage", "pay period (days)"},
	OnCheckAccess = function(self, client)
		return client:IsStaff()
	end,
	OnRun = function(self, client, target, wage, payRate)
		if (wage and wage < 0 or payRate and payRate <= 0) then
			return "@wageInvalid"
		end

		PLUGIN:SetPayroll(target, wage, payRate or PLUGIN:GetPayRate(target), target:GetData("wageBonus", 0), client)

		return "@wageUpdated", target:GetName()
	end
})

ix.command.Add("WageCooldownReset", {
	description = "@cmdWageCooldownReset",
	arguments = ix.type.character,
    privilege = "Manage Wages",
	OnCheckAccess = function(self, client)
		return client:IsStaff()
	end,
	OnRun = function(self, client, target)
		target:SetData("wageNextPay", nil)

		local targetPlayer = target:GetPlayer()

		if (IsValid(targetPlayer)) then
			targetPlayer:NotifyLocalized("wageCooldownWasResetYou")
		end

		return "@wageCooldownWasReset", target:GetName()
	end
})
