local PLUGIN = PLUGIN

PLUGIN.name = "Toggle Raise Key"
PLUGIN.author = "Maya"
PLUGIN.description = "Raises or lowers the weapon with a key, same as typing /ToggleRaise."

if (SERVER) then return end

local RAISE_KEY = KEY_G

function PLUGIN:PlayerButtonDown(client, button)
	if (button != RAISE_KEY or !IsFirstTimePredicted() or client != LocalPlayer()) then return end

	-- the player has their own bind on this key, don't do both
	-- another key can be used with: bind <key> "ix ToggleRaise"
	if (input.LookupKeyBinding(RAISE_KEY)) then return end

	if (!client:GetCharacter() or !client:Alive() or !IsValid(client:GetActiveWeapon())) then return end
	if (gui.IsGameUIVisible() or IsValid(vgui.GetKeyboardFocus())) then return end

	ix.command.Send("ToggleRaise")
end
