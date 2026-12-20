
local PLUGIN = PLUGIN

-- Helix has no hook for adding text to scoreboard rows, so the row panel gets a job line after its own Update.
-- The original is kept on the panel table so a lua refresh doesn't wrap it twice.
local ROW = vgui.GetControlTable("ixScoreboardRow")
ROW.UpdateWithoutJob = ROW.UpdateWithoutJob or ROW.Update

function ROW:Update()
	self:UpdateWithoutJob()
	PLUGIN:UpdateScoreboardJob(self)
end

-- Built like Helix's own name and description labels, mirrored to the right edge of the row.
function PLUGIN:CreateScoreboardJob(row)
	local panel = row:Add("Panel")
	panel:DockMargin(8, 0, 0, 0)
	panel:Dock(RIGHT)
	-- Docking goes by z position, so this has to come before the name and description or they take the full width first.
	panel:SetZPos(-1)
	panel:SetMouseInputEnabled(false)

	panel.department = panel:Add("DLabel")
	panel.department:DockMargin(0, 4, 4, 0)
	panel.department:Dock(TOP)
	panel.department:SetTextColor(color_white)
	panel.department:SetFont("ixGenericFont")
	panel.department:SetContentAlignment(6)

	panel.title = panel:Add("DLabel")
	panel.title:DockMargin(0, 0, 5, 0)
	panel.title:Dock(TOP)
	panel.title:SetTextColor(color_white)
	panel.title:SetFont("ixSmallFont")
	panel.title:SetContentAlignment(6)

	row.job = panel
end

function PLUGIN:UpdateScoreboardJob(row)
	local client = row.player
	local character = client:GetCharacter()
	local localCharacter = LocalPlayer():GetCharacter()
	local job

	-- Strangers only see "You do not recognize this person", so they don't get the job either.
	if (ix.config.Get("JobsSystemEnabled", true) and character and localCharacter and (client == LocalPlayer()
	or hook.Run("IsCharacterRecognized", localCharacter, character:GetID()) or hook.Run("IsPlayerRecognized", client))) then
		job = self:GetJob(character)
	end

	if (!IsValid(row.job)) then
		self:CreateScoreboardJob(row)
	end

	local panel = row.job
	local department = job and SH_DEPARTMENTS[job.department].name or ""
	local title = job and job.title or ""

	if (panel.department:GetText() == department and panel.title:GetText() == title) then
		return
	end

	panel.department:SetText(department)
	panel.department:SizeToContents()
	panel.title:SetText(title)
	panel.title:SizeToContents()

	-- The labels are stretched by their dock, so the width comes from their text plus the right margins.
	local departmentWidth = panel.department:GetContentSize()
	local titleWidth = panel.title:GetContentSize()

	panel:SetWide(math.max(departmentWidth + 4, titleWidth + 5))
	panel:SetVisible(job != nil)
	row:InvalidateLayout()
end

-- Adds the department and job to the YOU tab, under faction, class and money.
function PLUGIN:CreateCharacterInfo(panel)
	panel.department = panel:Add("ixListRow")
	panel.department:SetList(panel.list)
	panel.department:Dock(TOP)

	panel.job = panel:Add("ixListRow")
	panel.job:SetList(panel.list)
	panel.job:Dock(TOP)
end

function PLUGIN:UpdateCharacterInfo(panel, character)
	local job = ix.config.Get("JobsSystemEnabled", true) and self:GetJob(character) or nil

	-- Hidden rather than showing empty rows, the same way Helix hides the class row.
	panel.department:SetVisible(job != nil)
	panel.job:SetVisible(job != nil)

	if (!job) then return end

	panel.department:SetLabelText(L("jobDepartment"))
	panel.department:SetText(SH_DEPARTMENTS[job.department].name)
	panel.department:SizeToContents()

	panel.job:SetLabelText(L("jobTitle"))
	panel.job:SetText(job.title)
	panel.job:SizeToContents()
end
