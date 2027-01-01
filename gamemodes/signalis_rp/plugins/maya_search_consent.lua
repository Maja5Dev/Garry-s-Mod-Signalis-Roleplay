local PLUGIN = PLUGIN

PLUGIN.name = "Search Consent"
PLUGIN.author = "Maya"
PLUGIN.description = "Makes /CharSearch ask players who aren't restrained before they are searched."

local ANSWER_TIME = 20
local ASK_DELAY = 10
local MAX_DISTANCE = 128

ix.lang.AddTable("english", {
	searchConsentTitle = "Search",
	searchConsentQuestion = "%s wants to search you. They will see everything you carry and can take it.\nWalking away ends the search.",
	searchConsentAllow = "Allow",
	searchConsentRefuse = "Refuse",
	searchConsentAsked = "You ask to search them.",
	searchConsentRefused = "They don't let you search them.",
	searchConsentWait = "You have to wait before you can ask again.",
	searchConsentBusy = "Someone is already asking them.",
	searchConsentTooFar = "You are too far away from each other."
})

ix.config.Add("searchConsentTime", 2, "How many seconds it takes to search someone who agreed to it.", nil, {
	data = {min = 0, max = 30, decimals = 1},
	category = "Searching"
})

if (SERVER) then
	util.AddNetworkString("ixSearchConsent")

	ix.log.AddType("searchConsent", function(client, target, bAllowed)
		return string.format("%s %s a search by %s", target:Name(), bAllowed and "allowed" or "refused", client:Name())
	end)

	local function IsFree(client)
		return IsValid(client) and client:Alive() and client:GetCharacter() != nil and !client:IsRestricted()
			and !IsValid(client.ixRagdoll)
	end

	local function IsClose(client, target)
		return client:GetPos():DistToSqr(target:GetPos()) <= MAX_DISTANCE * MAX_DISTANCE
	end

	-- Returns a phrase if they can't be asked
	function PLUGIN:AskToSearch(client, target)
		if (!IsFree(client) or !IsFree(target)) then
			return "@notNow"
		end

		local request = target.ixSearchRequest

		if (request and request.time > CurTime()) then
			return "@searchConsentBusy"
		elseif ((client.ixNextSearchRequest or 0) > CurTime()) then
			return "@searchConsentWait"
		end

		client.ixNextSearchRequest = CurTime() + ASK_DELAY
		target.ixSearchRequest = {
			client = client,
			character = client:GetCharacter(),
			targetCharacter = target:GetCharacter(),
			time = CurTime() + ANSWER_TIME
		}

		net.Start("ixSearchConsent")
			net.WriteEntity(client)
		net.Send(target)

		return "@searchConsentAsked"
	end

	function PLUGIN:OpenSearch(client, target)
		if (!IsFree(client) or !IsFree(target)) then return end

		if (!IsClose(client, target)) then
			client:NotifyLocalized("searchConsentTooFar")
			return
		end

		local inventory = target:GetCharacter():GetInventory()

		if (ix.storage.InUse(inventory)) then
			client:NotifyLocalized("storageInUse")
			return
		end

		Schema:SearchPlayer(client, target)

		-- they aren't tied up and can leave at any time
		local name = "ixSearchConsent" .. client:SteamID64()

		timer.Create(name, 0.5, 0, function()
			if (!IsValid(client) or client.ixOpenStorage != inventory) then
				timer.Remove(name)
			elseif (!IsFree(client) or !IsValid(target) or !IsClose(client, target)) then
				timer.Remove(name)

				if (inventory.storageInfo) then
					ix.storage.Close(inventory)
				end
			end
		end)
	end

	net.Receive("ixSearchConsent", function(_, target)
		local bAllowed = net.ReadBool()
		local request = target.ixSearchRequest

		-- a second of tolerance, the window closes by itself at the same time
		if (!request or request.time + 1 < CurTime()) then return end
		target.ixSearchRequest = nil

		local client = request.client

		if (!IsFree(client) or client:GetCharacter() != request.character or target:GetCharacter() != request.targetCharacter) then
			return
		end

		ix.log.Add(client, "searchConsent", target, bAllowed)

		if (!bAllowed) then
			client:NotifyLocalized("searchConsentRefused")
			return
		end

		local time = ix.config.Get("searchConsentTime", 2)

		if (time <= 0) then
			PLUGIN:OpenSearch(client, target)
			return
		end

		client:SetAction("@storageSearching", time)
		client:DoStaredAction(target, function()
			PLUGIN:OpenSearch(client, target)
		end, time, function()
			if (IsValid(client)) then
				client:SetAction()
			end
		end, MAX_DISTANCE)
	end)
else
	net.Receive("ixSearchConsent", function()
		local client = net.ReadEntity()
		if (!IsValid(client)) then return end

		if (IsValid(PLUGIN.query)) then
			PLUGIN.query:Remove()
		end

		local function Answer(bAllowed)
			net.Start("ixSearchConsent")
				net.WriteBool(bAllowed)
			net.SendToServer()
		end

		local name = hook.Run("GetCharacterName", client, "ic") or client:Name()

		PLUGIN.query = Derma_Query(L("searchConsentQuestion", name), L("searchConsentTitle"),
			L("searchConsentAllow"), function()
				Answer(true)
			end,
			L("searchConsentRefuse"), function()
				Answer(false)
			end
		)

		local query = PLUGIN.query

		timer.Simple(ANSWER_TIME, function()
			if (IsValid(query)) then
				query:Remove()
				Answer(false)
			end
		end)
	end)
end
