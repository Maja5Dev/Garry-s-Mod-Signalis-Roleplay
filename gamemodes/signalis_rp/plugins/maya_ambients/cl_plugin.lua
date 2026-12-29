local PLUGIN = PLUGIN

net.Receive("ixAmbient", function()
	local name, index = net.ReadString(), net.ReadUInt(8)
	local position = net.ReadVector()
	local pitch, volume = net.ReadUInt(8), net.ReadFloat()
	local client = LocalPlayer()

	if !IsValid(client) or !client:GetCharacter() or !ix.option.Get("ambientsEnabled", true) then return end

	local ambient, path = PLUGIN.ambients[name], PLUGIN:GetAmbientSound(name, index)

	-- the sounds come from the server's content, someone could be missing it
	if !path or !file.Exists("sound/" .. path, "GAME") then return end

	sound.Play(path, position, ambient.level, pitch, math.min(volume * ix.option.Get("ambientsVolume", 1), 1))
end)
