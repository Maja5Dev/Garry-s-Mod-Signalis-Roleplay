
ITEM.name = "Cassette Base"
-- Copy of 8track.mdl with a skin per label: 0 eulenlieder, 1 toteninsel, 2 turned around, 3 safe room,
-- 4 double back, 5 home, 6 ariane, 7 falke, 8 the promise, 9 warm light, 10 standchen
ITEM.model = Model("models/eternalis/items/technical/8track_cassette.mdl")
ITEM.skin = 0
ITEM.description = "A looping, magnetic audio tape cassette."
ITEM.category = "Cassettes"
ITEM.width = 1
ITEM.height = 1
ITEM.weight = 0.05

-- The song a music box plays from this tape: its name, sound path (relative to sound/) and length in seconds.
-- To add a tape, make a file in items/cassettes with an ITEM.name and an ITEM.song.
ITEM.song = nil

function ITEM:GetDescription()
	if (self.song) then
		return string.format("A looping, magnetic audio tape cassette. The label reads \"%s\".", self.song.name)
	end

	return self.description
end
