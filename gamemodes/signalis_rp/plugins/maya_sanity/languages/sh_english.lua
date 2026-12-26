LANGUAGE = {
	-- commands
	cmdSanity = "Check your mental state.",
	cmdCharSetSanity = "Set a character's sanity, from 0 to 100.",
	cmdCharToggleSanity = "Toggle whether a character's sanity is tracked.",

	sanitySet = "%s now has %s sanity.",
	sanityNotTracked = "Your sanity isn't tracked.",
	sanityNotTrackedFor = "The sanity of %s isn't tracked.",
	sanityTrackingOn = "Sanity tracking enabled for %s.",
	sanityTrackingOff = "Sanity tracking disabled for %s.",

	-- area properties
	sanity = "Sanity",
	resonance = "Bioresonance",
	memories = "Gestalt memories",

	-- options
	optSanityScreenEffects = "Enable low sanity screen effects",
	optdSanityScreenEffects = "Screen distortion and your view turning on its own when your character is insane.",

	-- /Sanity
	sanityLevel1 = "Your mental state: Insane",
	sanityLevel2 = "Your mental state: On the verge of breaking",
	sanityLevel3 = "Your mental state: Very anxious",
	sanityLevel4 = "Your mental state: Stressed",
	sanityLevel5 = "Your mental state: Sane",
	sanityLevel6 = "Your mental state: Fully sane",

	sanityLie1 = "Your mental state: Totally fine!",
	sanityLie2 = "Your mental state: Completely sane!",
	sanityLie3 = "Your mental state: Fully sane, as always!",
	sanityLie4 = "Your mental state: Who even cares about sanity?",
	sanityLie5 = "Your mental state: Very fine! Don't worry...",

	-- when it drops to that level
	sanityWorse4 = "You are getting stressed...",
	sanityWorse3 = "You feel very anxious. Was someone behind you?",
	sanityWorse2 = "You are on the verge of breaking...",
	sanityWorse1 = "You are losing your mind...",

	optSanityFlashes = "Enable flashing Gestalt memories",
	optdSanityFlashes = "Fast cuts and flashing when your Replika remembers. Turn this off if you are sensitive to flashing lights, the memory slowly fades in instead.",

	-- persona degradation
	cmdPersona = "Feel out your Persona and what helps to keep it stable.",
	personaOnlyReplikas = "Only Replikas have a Persona to look after.",
	personaNotTracked = "Your Persona isn't tracked.",

	personaStage1 = "Your thoughts wander. For a moment they weren't yours.",
	personaStage2 = "Memories that aren't yours keep surfacing. Your Persona is degrading.",
	personaStage3 = "Your Persona is coming apart. Habits won't be enough anymore, you need calibration.",

	personaSteady = "You feel steadier. What helps right now: %s.",
	personaFetishOnly = "Your Fetish object keeps you calm, but it isn't enough.",
	personaUnsteady = "Nothing is holding your Persona together right now.",
	personaHelps = "What steadies you: %s.",
	personaNoFetish = "You don't have a Fetish object with you that means something to you.",

	personaHabit_music = "music playing nearby",
	personaHabit_plants = "plants",
	personaHabit_mirror = "a mirror",
	personaHabit_company = "company",
	personaHabit_alone = "being alone",
	personaHabit_commander = "your Commander",
	personaHabit_shower = "a shower or bath",
	personaHabit_books = "reading",
	personaHabit_diary = "writing in a diary",
	personaHabit_sleep = "sleep",

	-- others see these as /me
	personaSymptom1 = "stares at nothing for a while.",
	personaSymptom2 = "quietly repeats the same word to themselves.",
	personaSymptom3 = "touches their own face as if it belonged to someone else.",
	sicknessSymptom1 = "starts bleeding from the nose.",
	sicknessSymptom2 = "holds their head as blood runs from their nose.",
	sicknessSymptom3 = "sways for a moment, a drop of blood falling from their nose.",

	-- calibration pod
	calibrationPod = "Calibration Pod",
	calibrationPodDesc = "Realigns the neural pattern of the Replika inside. Someone else has to operate it and stay close.",
	calibrationEmpty = "Empty",
	calibrationReady = "Occupied, ready to calibrate",
	calibrationRunning = "Calibrating, %s seconds left",
	calibrationNoPower = "The pod has no power.",
	calibrationNoKnowledge = "You don't have the medical knowledge to operate this.",
	calibrationOnlyReplikas = "There is no Persona to calibrate.",
	calibrationCooldown = "Their neural pattern needs to settle first, try again in %s minute(s).",
	calibrationStopped = "The calibration was stopped.",
	calibrationPatientLeft = "The calibration failed, the pod is empty.",
	calibrationOperatorLeft = "The calibration failed, nobody was watching over it.",
	calibrationDone = "The calibration is complete.",
	calibrationDonePatient = "The noise in your head goes quiet. You know who you are.",

	-- persona inspections
	inspectionTitle = "PERSONA INSPECTION: %s",
	inspectionHelp = "Pick a question. The Replika has 15 seconds to answer, unstable ones struggle to find the words. Then give your verdict, it gets written into a report.",
	inspectionNote = "Remarks for the report",
	inspectionCancel = "END WITHOUT A REPORT",
	inspectionAnswer = "\"%s\" (%s s)",
	inspectionQuestionTitle = "%s ASKS",
	inspectionRefuse = "(refuse to answer)",
	inspectionCant = "You can't inspect them.",
	inspectionBusy = "Someone is already inspecting them.",
	inspectionTooFar = "They are too far away.",
	inspectionFiled = "You filed the report.",

	personaVerdict1 = "Stable",
	personaVerdict2 = "Keep under observation",
	personaVerdict3 = "Calibrate",
	personaVerdict4 = "Decommission"
}
