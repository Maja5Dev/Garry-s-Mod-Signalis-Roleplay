
-- method to play a sound on the client
if SERVER then
    local meta = FindMetaTable("Player")

	util.AddNetworkString("sendErrorSound")
	util.AddNetworkString("sendPlaySound")

	function meta:SendErrorSound()
		net.Start("sendErrorSound")
		net.Send(self)
	end

	function meta:SendPlaySound(snd)
		net.Start("sendPlaySound")
		    net.WriteString(snd)
		net.Send(self)
	end
end
if CLIENT then
	net.Receive("sendErrorSound", function()
		surface.PlaySound("eternalis/signalis_ui/no.wav")
	end)

	net.Receive("sendPlaySound", function()
		local snd = net.ReadString()
		if snd then
			surface.PlaySound(snd)
		end
	end)
end

-- Sounds
if CLIENT then
    -- char loaded
    hook.Add("CharacterLoaded", "CharacterLoadedSound", function(char)
        surface.PlaySound("eternalis/signalis_ui/character_selected.wav")
    end)

    -- char load failed
    hook.Add("CharacterLoadFailed", "CharacterLoadFailedSound", function(client, char)
        surface.PlaySound("eternalis/signalis_ui/no.wav")
    end)

    -- char creation limit failure
    hook.Add("OnCharacterLimitFailure", "OnCharacterLimitFailureSound", function(text)
        surface.PlaySound("eternalis/signalis_ui/no.wav")
    end)

    sound.Add({
        name = "signalis_keyboard_tap",
        channel = CHAN_AUTO,
        volume = 0.7,
        level = 60,
        pitch = 100,
        sound = "eternalis/signalis_ui/keyboard_tap.wav"
    })

    -- keyboard sound
    hook.Add("ChatTextChanged", "ChatTextChangedSound", function(text)
        -- surface.PlaySound only takes files, not sound scripts
        LocalPlayer():EmitSound("signalis_keyboard_tap")
    end)

    --cigarette sounds
    hook.Add("PlayerCigarInhaleSound", "Signalis_PlayerCigarInhaleSound", function(ply)
        local pitch = 100

        if ply:IsFemale() then
            pitch = 120
        end

        ply:EmitSound("cigainhale.wav", 65, pitch, 1, CHAN_WEAPON)
        return false
    end)

    hook.Add("PlayerStopCigarInhaleSound", "Signalis_PlayerStopCigarInhaleSound", function(ply)
        ply:StopSound("cigainhale.wav")
        return false
    end)

    hook.Add("PlayerCigarBreath1Sound", "Signalis_PlayerCigarBreath1Sound", function(ply, amt)
        local pitch = 100

        if ply:IsFemale() then
            pitch = 110
        end

        ply:EmitSound("cigabreath2.wav", 70, pitch, 0.7)
        return false
    end)

    hook.Add("PlayerCigarBreath2Sound", "Signalis_PlayerCigarBreath2Sound", function(ply, amt)
        local pitch = 130 - math.min(100, amt * 2), 0.4 + (amt * 0.005)

        if ply:IsFemale() then
            pitch = pitch * 1.2
        end

        ply:EmitSound("cigabreath1.wav", 70, pitch, 0.7)
        return false
    end)

else
    -- character saved
    hook.Add("OnCharacterCreated", "OnCharacterCreatedSound", function(client, char)
        client:SendPlaySound("eternalis/signalis_ui/save.wav")
    end)

    local replikaHurtSounds = {
        "eternalis/player/damage/hurt_1.wav",
        "eternalis/player/damage/hurt_2.wav"
    }

    -- no "male" in the file names, Helix replaces that with "female" for female characters
    local maleHurtSounds = {
        "eternalis/player/damage/hurt_gestalt_m_1.wav",
        "eternalis/player/damage/hurt_gestalt_m_2.wav",
        "eternalis/player/damage/hurt_gestalt_m_3.wav",
        "eternalis/player/damage/hurt_gestalt_m_4.wav",
        "eternalis/player/damage/hurt_gestalt_m_5.wav",
        "eternalis/player/damage/hurt_gestalt_m_6.wav",
        "eternalis/player/damage/hurt_gestalt_m_7.wav",
        "eternalis/player/damage/hurt_gestalt_m_8.wav"
    }

    local femaleHurtSounds = {
        "eternalis/player/damage/hurt_gestalt_f_1.wav",
        "eternalis/player/damage/hurt_gestalt_f_2.wav",
        "eternalis/player/damage/hurt_gestalt_f_3.wav",
        "eternalis/player/damage/hurt_gestalt_f_4.wav",
        "eternalis/player/damage/hurt_gestalt_f_5.wav",
        "eternalis/player/damage/hurt_gestalt_f_6.wav",
        "eternalis/player/damage/hurt_gestalt_f_7.wav",
        "eternalis/player/damage/hurt_gestalt_f_8.wav"
    }

    hook.Add("GetPlayerPainSound", "Signalis_GetPlayerPainSound", function(client)
        if client:IsReplika() then
            local snd = table.Random(replikaHurtSounds)
            client:SendPlaySound(snd)
            return snd
        end

        -- Helix has the drowning sounds
        if client:WaterLevel() < 3 then
            return table.Random(client:IsFemale() and femaleHurtSounds or maleHurtSounds)
        end
    end)
end

