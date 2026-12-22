local PLUGIN = PLUGIN

util.AddNetworkString("ixWageCollectOpen")
util.AddNetworkString("ixWageCollect")
util.AddNetworkString("ixWagePersonnelOpen")
util.AddNetworkString("ixWageSetPay")

local COLLECT_SOUND = "buttons/button14.wav"
local ERROR_SOUND = "buttons/button10.wav"
local USE_DISTANCE = 96 * 96

ix.log.AddType("wageCollect", function(client, amount)
	return string.format("%s collected a paycheck of %s.", client:Name(), ix.currency.Get(amount))
end)

ix.log.AddType("wageSet", function(client, target, wage, payRate, bonus)
	return string.format("%s set the payroll of %s to %s a day, every %s day(s), with a one-time bonus of %s.",
		client:Name(), target, wage, payRate, ix.currency.Get(bonus))
end)

local function Jobs()
	return ix.plugin.Get("maya_jobs_system")
end

-- net.ReadFloat can give NaN or infinity to a client that sends garbage.
local function IsValidNumber(number)
	return number == number and number != math.huge and number != -math.huge
end

-- The smallest coin is a quarter rationmark.
function PLUGIN:RoundMoney(amount)
	return math.Round(amount * 4) / 4
end

function PLUGIN:GetJobWage(job)
	return job.wage or self.defaultWages[job.importance] or 0
end

function PLUGIN:GetDailyWage(character)
	local job = Jobs():GetJob(character)

	return job and character:GetData("wage", self:GetJobWage(job)) or 0
end

function PLUGIN:GetPayRate(character)
	return character:GetData("wagePayRate", ix.config.Get("wageDefaultPayRate"))
end

-- Characters who collect more often get a bonus, which falls off evenly until the no-bonus interval.
function PLUGIN:CalculateBonusPercent(payRate)
	local maxBonusDays = ix.config.Get("wageMaxBonusInterval") / 24
	local noBonusDays = ix.config.Get("wageNoBonusInterval")
	local maxBonus = ix.config.Get("wageMaxBonusPercent")

	if (payRate <= maxBonusDays) then
		return maxBonus
	elseif (payRate >= noBonusDays) then
		return 0
	end

	return maxBonus * (noBonusDays - payRate) / (noBonusDays - maxBonusDays)
end

function PLUGIN:CalculatePaycheck(character)
	local payRate = self:GetPayRate(character)
	local dailyWage = self:GetDailyWage(character)
	local basePay = dailyWage * payRate
	local bonusPercent = self:CalculateBonusPercent(payRate)
	local oneTimeBonus = character:GetData("wageBonus", 0)

	return {
		dailyWage = dailyWage,
		payRate = payRate,
		basePay = self:RoundMoney(basePay),
		bonusPercent = math.Round(bonusPercent, 1),
		oneTimeBonus = oneTimeBonus,
		amount = self:RoundMoney(basePay * (1 + bonusPercent / 100) + oneTimeBonus)
	}
end

function PLUGIN:GetNextPayIn(character)
	return math.max(character:GetData("wageNextPay", 0) - os.time(), 0)
end

-- Same ownership check the ID card base uses for its own actions.
function PLUGIN:HasIDCard(character)
	for _, item in pairs(character:GetInventory():GetItemsByBase("base_id_cards")) do
		local charID = item:GetData("charId")

		if (charID == character:GetID() or (charID == nil and item:GetData("name") == character:GetName())) then
			return true
		end
	end

	return false
end

-- Returns why the character can't collect, or nothing if they can.
function PLUGIN:GetCollectError(character)
	if (!Jobs():GetJob(character)) then
		return "wageNoJob"
	elseif (ix.config.Get("wageRequireIDCard") and !self:HasIDCard(character)) then
		return "wageNoIDCard"
	end
end

function PLUGIN:OpenCollectTerminal(client, terminal)
	local character = client:GetCharacter()

	if (!character) then return end

	local errorPhrase = self:GetCollectError(character)

	if (errorPhrase) then
		client:EmitSound(ERROR_SOUND)
		client:NotifyLocalized(errorPhrase)
		return
	end

	local info = self:CalculatePaycheck(character)
	info.job = Jobs():GetJobTitle(character)
	info.nextPayIn = self:GetNextPayIn(character)

	net.Start("ixWageCollectOpen")
		net.WriteEntity(terminal)
		net.WriteTable(info)
	net.Send(client)
end

function PLUGIN:CollectPaycheck(client, terminal)
	local character = client:GetCharacter()

	if (!character or !IsValid(terminal) or terminal:GetClass() != "ix_wage_terminal") then return end

	if (client:GetPos():DistToSqr(terminal:GetPos()) > USE_DISTANCE) then
		client:NotifyLocalized("wageTooFar")
		return
	end

	local errorPhrase = self:GetCollectError(character)

	if (errorPhrase) then
		client:NotifyLocalized(errorPhrase)
		return
	end

	local nextPayIn = self:GetNextPayIn(character)

	if (nextPayIn > 0) then
		client:NotifyLocalized("wageCooldown", string.NiceTime(nextPayIn))
		return
	end

	local paycheck = self:CalculatePaycheck(character)

	if (paycheck.amount <= 0) then
		client:NotifyLocalized("wageNothing")
		return
	end

	local payRateSeconds = paycheck.payRate * 86400

	character:GiveMoney(paycheck.amount)
	character:SetData("wageLastPaid", os.time())
	character:SetData("wageNextPay", os.time() + payRateSeconds)
	character:SetData("wageBonus", nil)

	terminal:EmitSound(COLLECT_SOUND)
	client:NotifyLocalized("wageCollected", ix.currency.Get(paycheck.amount), string.NiceTime(payRateSeconds))
	ix.log.Add(client, "wageCollect", paycheck.amount)
end

function PLUGIN:IsManager(client)
	local character = client:GetCharacter()
	local job = character and Jobs():GetJob(character)

	return client:IsStaff() or (job != nil and job.manager_of_department)
end

-- Uses the same rules as handing out jobs, except managers can't raise their own wage.
function PLUGIN:CanManageWage(client, character)
	local job = Jobs():GetJob(character)

	if (!job) then
		return false
	end

	return client:IsStaff() or (client:GetCharacter() != character and Jobs():CanManageJob(client, job))
end

function PLUGIN:OpenPersonnelTerminal(client, terminal)
	if (!client:GetCharacter()) then return end

	if (!self:IsManager(client)) then
		client:EmitSound(ERROR_SOUND)
		client:NotifyLocalized("wageNotManager")
		return
	end

	local entries = {}

	for _, target in ipairs(player.GetAll()) do
		local character = target:GetCharacter()

		if (character and target:GetPos():Distance(terminal:GetPos()) <= self.personnelRadius
		and self:CanManageWage(client, character)) then
			entries[#entries + 1] = {
				charID = character:GetID(),
				name = character:GetName(),
				job = Jobs():GetJobTitle(character),
				jobWage = self:GetJobWage(Jobs():GetJob(character)),
				wage = character:GetData("wage"),
				dailyWage = self:GetDailyWage(character),
				payRate = self:GetPayRate(character),
				bonus = character:GetData("wageBonus", 0)
			}
		end
	end

	client:EmitSound(COLLECT_SOUND)

	net.Start("ixWagePersonnelOpen")
		net.WriteEntity(terminal)
		net.WriteTable(entries)
	net.Send(client)
end

-- A wage of nil goes back to the job's own wage.
function PLUGIN:SetPayroll(character, wage, payRate, bonus, client)
	character:SetData("wage", wage and self:RoundMoney(wage) or nil)
	character:SetData("wagePayRate", math.Round(payRate, 2))
	character:SetData("wageBonus", bonus > 0 and self:RoundMoney(bonus) or nil)

	ix.log.Add(client, "wageSet", character:GetName(), ix.currency.Get(self:GetDailyWage(character)), payRate, bonus)
end

net.Receive("ixWageCollect", function(_, client)
	PLUGIN:CollectPaycheck(client, net.ReadEntity())
end)

net.Receive("ixWageSetPay", function(_, client)
	local terminal = net.ReadEntity()
	local character = ix.char.loaded[net.ReadUInt(32)]
	local wage, payRate, bonus = net.ReadFloat(), net.ReadFloat(), net.ReadFloat()

	if (!IsValid(terminal) or terminal:GetClass() != "ix_wage_personnel_terminal") then return end

	if (client:GetPos():DistToSqr(terminal:GetPos()) > USE_DISTANCE) then
		client:NotifyLocalized("wageTooFar")
		return
	end

	local target = character and character:GetPlayer()

	if (!IsValid(target) or target:GetPos():Distance(terminal:GetPos()) > PLUGIN.personnelRadius
	or !PLUGIN:CanManageWage(client, character)) then
		client:NotifyLocalized("wageCannotManage", character and character:GetName() or "?")
		return
	end

	-- The client sends a negative wage to go back to the job's own wage.
	if (!IsValidNumber(wage) or !IsValidNumber(payRate) or !IsValidNumber(bonus)
	or payRate < 0.1 or payRate > 30 or bonus < 0) then
		client:NotifyLocalized("wageInvalid")
		return
	end

	local maximum = ix.config.Get("wageMaxDaily")

	if (wage > maximum or bonus > maximum) then
		client:NotifyLocalized("wageTooHigh", ix.currency.Get(maximum))
		return
	end

	PLUGIN:SetPayroll(character, wage >= 0 and wage or nil, payRate, bonus, client)
	terminal:EmitSound(COLLECT_SOUND)
	client:NotifyLocalized("wageUpdated", character:GetName())
end)

-- A new job gets that job's wage. The cooldown is kept so changing jobs can't be used to get paid again, and someone who
-- had no job starts working towards their first paycheck instead of collecting it straight away.
function PLUGIN:CharacterJobChanged(character, oldJobID, newJobID)
	character:SetData("wage", nil)
	character:SetData("wageBonus", nil)

	if (oldJobID == "" and newJobID != "") then
		character:SetData("wageNextPay", os.time() + self:GetPayRate(character) * 86400)
	end
end

function PLUGIN:SaveData()
	local data = {}

	for _, class in ipairs({"ix_wage_terminal", "ix_wage_personnel_terminal"}) do
		for _, entity in ipairs(ents.FindByClass(class)) do
			data[#data + 1] = {
				class = class,
				model = entity:GetModel(),
				pos = entity:GetPos(),
				angles = entity:GetAngles()
			}
		end
	end

	self:SetData(data)
end

function PLUGIN:LoadData()
	for _, info in ipairs(self:GetData({})) do
		local entity = ents.Create(info.class)

		if (!IsValid(entity)) then continue end

		entity.savedModel = info.model
		entity:SetPos(info.pos)
		entity:SetAngles(info.angles)
		entity:Spawn()
	end
end
