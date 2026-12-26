local PLUGIN = PLUGIN

PLUGIN.inspectionRange = 150
PLUGIN.inspectionTime = 15 -- seconds the Replika has for each question
PLUGIN.inspectionQuestions = 6 -- how many the Protektor gets to pick from
PLUGIN.inspectionNoteLength = 300

-- in the order of the buttons, phrases personaVerdict1-4
PLUGIN.verdicts = {"stable", "observe", "calibrate", "decommission"}

-- What Protektors can ask. The first answer is what a stable Replika would say. The more degraded someone is, the harder
-- the answers are to read, the Protektor only sees what they picked and how long it took.
PLUGIN.questions = {
	{"State your designation.", {"%s.", "I had another name.", "Which one of me?"}},
	{"Do you remember being a Gestalt?", {"No. I was made in a factory.", "There was a beach. And music.", "Only when I sleep."}},
	{"Describe the last dream you had.", {"Nothing worth reporting.", "Someone was waiting for me.", "I am not sure that I woke up."}},
	{"Have you kept your diary up to date?", {"Yes, every day.", "The handwriting is not mine.", "The pages were already full."}},
	{"Who made you?", {"AEON. For the Nation.", "Someone who missed me.", "Nobody. I was always here."}},
	{"What do you see in the mirror?", {"My unit, in regulation condition.", "Her face.", "It moves too late."}},
	{"You are ordered into a flooded sector. What do you do?", {"I follow the order.", "I have already been there.", "It is calling from below."}},
	{"How many units are in your cadre?", {"The number on the roster.", "One more than yesterday.", "We are all the same one."}},
	{"Repeat after me: the Nation provides.", {"The Nation provides.", "Remember our promise.", "The Nation. The Nation. The Nation."}},
	{"Did you hear voices on the radio today?", {"Only scheduled broadcasts.", "They were reading my number.", "They never stop."}},
	{"Do you own anything that you would not give up?", {"Only what was issued to me.", "A photograph. I don't know them.", "I can't tell you."}},
	{"What day is it?", {"The same as on your calendar.", "The day we landed.", "It has been this day for a while."}}
}

ix.config.Add("personaInspectors", true, "Whether only Protektors, administration and staff can inspect Personas, off lets anyone do it", nil, {
	category = "Persona"
})

function PLUGIN:CanInspect(client, target)
	if !IsValid(target) or !target:IsPlayer() or target == client or !target:GetCharacter() or !target:Alive()
	or !client:GetCharacter() or !client:Alive() or !target:IsReplika() then
		return false
	end

	if client:GetPos():DistToSqr(target:GetPos()) > self.inspectionRange * self.inspectionRange then
		return false
	end

	if client:IsStaff() or !ix.config.Get("personaInspectors", true) then return true end

	local class = ix.class.GetClass(client:GetCharacter().vars.class)

	return class != nil and (class.isProtektor == true or class.isAdministration == true)
end
