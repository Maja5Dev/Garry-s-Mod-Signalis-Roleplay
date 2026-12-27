
-- from the traits plugin, 1 when it's not there
local function getTraitMultiplier(client, name)
    return client.GetTraitMultiplier and client:GetTraitMultiplier(name) or 1
end

local function hasTraitField(client, name)
    return client.GetTraitField and client:GetTraitField(name) != nil
end

hook.Add("InitializedConfig", "BioresonanceTelepathy", function()

    -- Thinking
    ix.chat.Register("think", {
        format = "%s thinks \"%s\"",
        GetColor = function(self, speaker, text)
            local color = ix.chat.classes.ic:GetColor(speaker, text)

            return Color(color.r, color.g - 45, color.b - 45)
        end,
        CanHear = function(self, speaker, listener)
            if !speaker:Alive() then return false end
            if listener == speaker then return true end

            if !listener:IsBioresonant() then
                return false
            end

            local dist = speaker:GetPos():Distance(listener:GetPos())

            local range = ix.config.Get("chatRange", 280) * 1.2
                * getTraitMultiplier(speaker, "think_leak") * getTraitMultiplier(listener, "think_hearing")

            if dist <= range then
                return true
            end

            return false
        end,
        CanSay = function(self, speaker, text)
            return speaker:Alive()
        end,
        prefix = {"/Think", "/Th"},
        description = "@cmdThink"
    })

    -- Close range action
    ix.chat.Register("mec", {
        format = "** %s %s",
        GetColor = function(self, speaker, text)
            local color = ix.chat.classes.ic:GetColor(speaker, text)

            -- Make the whisper chat slightly darker than IC chat.
            return Color(color.r - 35, color.g - 35, color.b - 35)
        end,
        CanHear = ix.config.Get("chatRange", 280) * 0.5,
        prefix = {"/Mec", "/ActionClose"},
        description = "@cmdMec",
        indicator = "chatPerforming",
        deadCanChat = true
    })

    -- Screaming, carries twice as far as a yell.
    ix.chat.Register("scream", {
        format = "%s screams \"%s\"",
        GetColor = function(self, speaker, text)
            -- Brighter when looking at the screamer, like the green of normal IC.
            if (LocalPlayer():GetEyeTrace().Entity == speaker) then
                return Color(255, 100, 100)
            end

            return Color(220, 40, 40)
        end,
        CanHear = ix.config.Get("chatRange", 280) * 4,
        prefix = {"/S", "/Scream"},
        description = "@cmdScream",
        indicator = "chatYelling"
    })

    -- Telepathy around chat.
    ix.chat.Register("t", {
        format = "%s says telepathically \"%s\"",
        GetColor = function(self, speaker, text)
            local color = ix.chat.classes.ic:GetColor(speaker, text)

            return Color(color.r, color.g - 45, color.b - 45)
        end,
        CanHear = function(self, speaker, listener)
            local dist = speaker:GetPos():Distance(listener:GetPos())

            if dist <= ix.config.Get("chatRange", 280) * 1.2 * getTraitMultiplier(speaker, "telepathy") then
                return true
            end

            return false
        end,
        CanSay = function(self, speaker, text)
            if !speaker:Alive() then return false end

            if !speaker:IsBioresonant() then
                speaker:NotifyLocalized("notBioresonant")
                return false
            end

            return true
        end,
        prefix = {"/T", "/Telepathy"},
        description = "@cmdT"
    })

    -- Telepathy around for bioresonants chat.
    ix.chat.Register("tbr", {
        format = "%s says telepathically \"%s\"",
        GetColor = function(self, speaker, text)
            local color = ix.chat.classes.ic:GetColor(speaker, text)

            return Color(color.r, color.g - 60, color.b - 60)
        end,
        CanHear = function(self, speaker, listener)
            if listener:IsBioresonant() or hasTraitField(listener, "hears_telepathy") or hasTraitField(speaker, "leaks_telepathy") then
                local dist = speaker:GetPos():Distance(listener:GetPos())

                if dist <= ix.config.Get("chatRange", 280) * 1.2 * getTraitMultiplier(speaker, "telepathy") then
                    return true
                end
            end

            return false
        end,
        CanSay = function(self, speaker, text)
            if !speaker:Alive() then return false end

            if !speaker:IsBioresonant() then
                speaker:NotifyLocalized("notBioresonant")
                return false
            end

            return true
        end,
        prefix = {"/TBR"},
        description = "@cmdTBR"
    })

    ix.chat.Register("tpm", {
        format = "%s telepathically says to %s: %s",
        color = Color(125, 150, 75, 255),
        OnChatAdd = function(self, speaker, text, bAnonymous, data)
            chat.AddText(self.color, string.format(self.format, speaker:GetName(), data.target:GetName(), text))
        end,
        CanHear = function(self, speaker, listener)
            local dist = speaker:GetPos():Distance(listener:GetPos())

            if dist <= ix.config.Get("chatRange", 280) then
                return true
            end

            return false
        end,
        CanSay = function(self, speaker, text)
            if !speaker:Alive() then return false end
            
            if !speaker:IsBioresonant() then
                speaker:NotifyLocalized("notBioresonant")
                return false
            end

            return true
        end
    })

    ix.chat.Register("tpmit", {
        format = "%s",
        color = Color(125, 150, 75, 255),
        OnChatAdd = function(self, speaker, text, bAnonymous, data)
            chat.AddText(self.color, string.format(self.format, text))
        end,
        CanHear = function(self, speaker, listener)
            local dist = speaker:GetPos():Distance(listener:GetPos())

            if dist <= ix.config.Get("chatRange", 280) then
                return true
            end

            return false
        end,
        CanSay = function(self, speaker, text)
            if !speaker:Alive() then return false end

            if !speaker:IsBioresonant() then
                speaker:NotifyLocalized("notBioresonant")
                return false
            end

            return true
        end
    })

    -- Telepathy to one person
    ix.command.Add("TPM", {
        description = "@cmdTPM",
        arguments = {
            ix.type.player,
            ix.type.text
        },
        OnRun = function(self, client, target, message)
            if !client:Alive() then return false end

            if !client:IsBioresonant() then
                client:NotifyLocalized("notBioresonant")
                return false
            end

            if client != target then
			    ix.chat.Send(client, "tpm", message, false, {client, target}, {target = target})
            end
        end
    })

    -- Telepathy to one person
    ix.command.Add("TPMIT", {
        description = "@cmdTPMIT",
        arguments = {
            ix.type.player,
            ix.type.text
        },
        OnRun = function(self, client, target, message)
            if !client:IsBioresonant() then
                client:NotifyLocalized("notBioresonant")
                return false
            end

            if client != target then
			    ix.chat.Send(client, "tpmit", message, false, {client, target})
            end
        end
    })
end)
