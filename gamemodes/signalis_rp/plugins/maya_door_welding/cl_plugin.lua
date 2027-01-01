-- The welder hides the pistol that its hands come from, but not the hands
function PLUGIN:PreDrawPlayerHands(hands, viewModel, client, weapon)
	if (weapon:GetClass() == "ix_welder") then
		render.SetBlend(1)
	end
end
