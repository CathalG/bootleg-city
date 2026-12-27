extends Node
## Writes docs/GLOSSARY.md: every line in LineDefs and VoiceDefs, and which picture, walk
## sheet and sound each kind of building and person has or still needs.
## Run after changing the lines or adding city art, portraits or shop sounds:
##   godot --headless --path . res://tools/make_glossary.tscn
## tests/test_dialogue.tscn fails while the file is out of date.

const PATH := "res://docs/GLOSSARY.md"
const MISSING := "**needed**"
## VoiceDefs.KINDS, for a reader.
const KIND_WORDS := {"violence": "violence or a robbery", "torch": "a fire", "kill": "a killing", "squeeze": "a shakedown", "kindness": "a gift to the neighbourhood",
	"law": "a bribe", "presence": "your men about", "trade": "you open for business"}

## Kind of person -> [who, portrait kind, walk sheet folder, walk sheet kind,
## LineDefs.GREET roles]. Same rules as Portraits.
const PEOPLE := [
	["Gangster, captain, recruit", "gangster", "gangsters", "gangster", "boss, captain, gangster, recruit, jailed"],
	["Man in business", "businessman", "citizens", "businessman", "owner, paying, holdout, front, rival, landlord, citizen"],
	["Working man", "workman", "citizens", "workman", "as above"],
	["Young man", "young-man", "citizens", "young-man", "as above"],
	["Older man", "older-man", "citizens", "older-man", "as above"],
	["Woman", "woman", "citizens", "woman-day", "as above"],
	["Woman, evening dress", "woman-evening", "citizens", "woman-evening", "as above"],
	["Older woman", "older-woman", "citizens", "older-woman", "as above"],
	["Child", "newsboy", "citizens", "newsboy", "child"],
	["Policeman", "police", "citizens", "police", "police"],
	["Priest", "priest", "citizens", "priest", "priest"],
]


func _ready() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(build())
	f.close()
	print("wrote ", PATH)
	get_tree().quit()


static func build() -> String:
	var o: Array[String] = ["# Glossary: who says what, and what each thing still needs", "",
		"Written by `tools/make_glossary.tscn` from `scripts/data/line_defs.gd`, `scripts/data/voice_defs.gd` and the asset folders. Change those, not this file, then run it again.", "",
		"%d lines in all. A voice recording for a line is to be named after its key: `greet/owner/afraid/0` is the first line under Greetings, owner, afraid. No voices are recorded yet." % count(), "",
		"Contents: [Torch, for the first voices](#torch-for-the-first-voices), [Buildings](#buildings), [People](#people), [Greetings](#greetings), [Communities](#communities), [Taking an order](#taking-an-order), [Doing the job](#doing-the-job), [How it went](#how-it-went), [Bystanders](#bystanders), [The police](#the-police).", ""]
	o.append_array(_torch())
	o.append_array(["",
		"## Buildings", "", "The greeting is what an owner says who has no strong feelings about you.", "",
		"| Building | Picture | Sound | Greeting |", "|---|---|---|---|"])
	for key: String in Business.EconType.keys():
		var art: Array = [IsoCityView.ECON_ART.get(key, "")] if key != "RESIDENCE" else IsoCityView.RESIDENCE_ART
		art = IsoCityView.ECON_VARIANTS.get(key, art)
		var have := art.filter(func(a): return ResourceLoader.exists("res://assets/art/sprites/%s.png" % a))
		var picture := MISSING if have.is_empty() else ("`%s`" % have[0] if have.size() == 1 else "%d looks" % have.size())
		var sounds: Array = CityAudio.SHOP_SOUNDS.get(key, [])
		var sound := "none planned"
		if not sounds.is_empty():
			var found := sounds.filter(func(s): return not CityAudio._load_variants("shops", "shop_" + s, false).is_empty())
			sound = "`shop_%s`" % found[0] if not found.is_empty() else "%s `shop_%s`" % [MISSING, sounds[0]]
		var said: String = {"RESIDENCE": "see Greetings, landlord", "CHURCH": "see Greetings, priest", "POLICE_STATION": "see Greetings, police"}.get(key, "")
		o.append("| %s | %s | %s | %s |" % [BusinessDefs.display_name(Business.EconType[key]), picture, sound, said if said != "" else _said(LineDefs.BUSINESS.get(key, []))])

	o.append_array(["", "## People", "", "| Who | Portraits | Walk sheet | Greetings used | Voice |", "|---|---|---|---|---|"])
	for p in PEOPLE:
		var faces: Dictionary = Portraits._index(Portraits.KINDS).get(p[1], {})
		var n := 0
		for skin in faces:
			n += faces[skin].size()
		var walks: Array = Portraits._index("res://assets/art/sprites/%s/" % p[2]).keys().filter(func(k): return k.begins_with(p[3]))
		o.append("| %s | %s | %s | %s | %s |" % [p[0], "%d (%s)" % [n, ", ".join(faces.keys())] if n > 0 else MISSING,
			"`%s`" % "`, `".join(walks) if not walks.is_empty() else MISSING, p[4], MISSING])

	o.append_array(["", "## Greetings", "", "Said when someone is picked. `greet/<who>/<mood>/<number>`", "", "| Who | Mood | Lines |", "|---|---|---|"])
	for who in LineDefs.GREET:
		for mood in LineDefs.GREET[who]:
			o.append("| %s | %s | %s |" % [who, mood, _said(LineDefs.GREET[who][mood])])

	o.append_array(["", "## Communities", "", "How each community talks, on top of the lines everyone shares. Citizens greet you this way two times in three. `voice/<community>/...`. *(born abroad)* marks a line only an immigrant says.", ""])
	for g in VoiceDefs.GROUPS:
		var v: Dictionary = VoiceDefs.GROUPS[g]
		o.append_array(["### %s" % PopulationDefs.label(g), "", "| When | Lines |", "|---|---|"])
		for mood in v["greet"]:
			o.append("| Greeting, %s | %s |" % [mood, _said(v["greet"][mood])])
		for kind in v["react"]:
			o.append("| Sees %s | %s |" % [KIND_WORDS[kind], _said(v["react"][kind])])
		o.append("| Their place is torched | %s |" % _said(v["victim"]["torch"]))
		o.append("| Hurt or robbed, and hostile | %s |" % _said(v["victim"]["hurt"]))
		o.append("| Working for you | %s |" % _said(v["work"]))
		o.append("")

	o.append_array(["", "## Taking an order", "", "`accept/<action>/<number>`", "", "| Order | Lines |", "|---|---|"])
	for a in LineDefs.ACCEPT:
		o.append("| %s | %s |" % [_action(a), _said(LineDefs.ACCEPT[a])])

	o.append_array(["", "## Doing the job", "", "What your man says in the middle of it. Hotheads (aggressive) and loyal men (respectful) mix in their own. Not played in the game yet. `doing/<action>/<mood>/<number>`", "", "| Order | Mood | Lines |", "|---|---|---|"])
	for a in VoiceDefs.DOING:
		for mood in VoiceDefs.DOING[a]:
			o.append("| %s | %s | %s |" % [_action(a), "Francie" if ActionCatalog.is_money(a) else mood, _said(VoiceDefs.DOING[a][mood])])

	o.append_array(["", "## How it went", "", "`outcome/<action>/<outcome>/<who>/<mood>/<number>`, without the mood where there is only one tone. An outcome an action has no lines for uses the ones under Any order, or Any money move.", "",
		"| Order | Outcome | Who | Mood | Lines |", "|---|---|---|---|---|"])
	for a in LineDefs.OUTCOMES:
		for outcome in LineDefs.OUTCOMES[a]:
			var sides: Dictionary = LineDefs.OUTCOMES[a][outcome]
			for side in sides:
				var who: String = {"doer": "your man", "victim": "the owner"}.get(side, LineDefs.STOCK["police" if a == "bribe" else side][0] if a in ["donate", "bribe"] and side != "doer" else side)
				if side == "doer" and (a == "money" or ActionCatalog.is_money(a)):
					who = "Francie"
				if sides[side] is Array:
					o.append("| %s | %s | %s | | %s |" % [_action(a), _words(outcome), who, _said(sides[side])])
				else:
					for mood in sides[side]:
						o.append("| %s | %s | %s | %s | %s |" % [_action(a), _words(outcome), who, mood, _said(sides[side][mood])])

	o.append_array(["", "## Bystanders", "", "What people nearby make of it, by how they feel about you. Half the time they use their community's words instead. Not played in the game yet. `react/<action>/<mood>/<number>`", "", "| Order | Mood | Lines |", "|---|---|---|"])
	for a in VoiceDefs.REACT:
		for mood in VoiceDefs.REACT[a]:
			o.append("| %s | %s | %s |" % [_action(a), mood, _said(VoiceDefs.REACT[a][mood])])
	o.append_array(["", "Children, priests and policemen have their own. A policeman you pay is under respectful. `react/<who>/<what>/<number>`", "", "| Who | Sees | Mood | Lines |", "|---|---|---|---|"])
	for who in VoiceDefs.ROLE_REACT:
		for kind in VoiceDefs.ROLE_REACT[who]:
			var said: Variant = VoiceDefs.ROLE_REACT[who][kind]
			if said is Array:
				said = {"": said}
			for mood in said:
				o.append("| %s | %s | %s | %s |" % [who, KIND_WORDS[kind], mood, _said(said[mood])])

	o.append_array(["", "## Rival gangs against you", "", "`rival/<event>/<outcome>/<who>/<number>`. {rival} is the gang.", "", "| Event | Outcome | Who | Lines |", "|---|---|---|---|"])
	for event in LineDefs.RIVALS:
		for outcome in LineDefs.RIVALS[event]:
			for side in LineDefs.RIVALS[event][outcome]:
				o.append("| %s | %s | %s | %s |" % [event, _words(outcome), "your man" if side == "messenger" else "the owner", _said(LineDefs.RIVALS[event][outcome][side])])

	o.append_array(["", "## The police", "", "`police/<event>/<who>/<number>`", "", "| Event | Who | Lines |", "|---|---|---|"])
	for event in LineDefs.POLICE:
		for side in LineDefs.POLICE[event]:
			o.append("| %s | %s | %s |" % [event, "the man taken" if side == "victim" else "the police", _said(LineDefs.POLICE[event][side])])

	o.append_array(["", "## A neglected racket", "", "Said by whoever minds the shop over it. `neglect/<racket>/<stage>/<number>`. {gang} is the nearest rival.", "", "| Racket | Stage | Lines |", "|---|---|---|"])
	for id in LineDefs.NEGLECT:
		for stage in LineDefs.NEGLECT[id]:
			o.append("| %s | %s | %s |" % [RacketDefs.racket_name(id), stage, _said(LineDefs.NEGLECT[id][stage])])
	return "\n".join(o) + "\n"


## Every torch line on its own row with its key, in the order a torching plays.
static func _torch() -> Array:
	var o: Array = ["## Torch, for the first voices", "", "Everything anyone says about a torching, in the order it plays. The key is the recording's file name.", "",
		"| When | Voice | Tone | Line | Key |", "|---|---|---|---|---|"]
	var add := func(when: String, voice: String, key: String, said: Variant):
		var by_mood: Dictionary = said if said is Dictionary else {"": said}
		for mood in by_mood:
			for i in by_mood[mood].size():
				o.append("| %s | %s | %s | %s | `%s%s/%d` |" % [when, voice, mood, _said([by_mood[mood][i]]).replace("{boss}", "Mr. Hulahan"), key, "/" + mood if mood != "" else "", i])
	add.call("Takes the order", "Gangster", "accept/torch", LineDefs.ACCEPT["torch"])
	add.call("Throws it", "Gangster", "doing/torch", VoiceDefs.DOING["torch"])
	add.call("Sees the fire", "Anyone", "react/torch", VoiceDefs.REACT["torch"])
	for g in VoiceDefs.GROUPS:
		add.call("Sees the fire", PopulationDefs.label(g), "voice/%s/react/torch" % g, VoiceDefs.GROUPS[g]["react"]["torch"])
	for who in VoiceDefs.ROLE_REACT:
		add.call("Sees the fire", who.capitalize(), "react/%s/torch" % who, VoiceDefs.ROLE_REACT[who]["torch"])
	for outcome in ["done", "failed"]:
		var when := "It burns down" if outcome == "done" else "It's put out"
		add.call(when, "Gangster", "outcome/torch/%s/doer" % outcome, LineDefs.OUTCOMES["torch"][outcome]["doer"])
		add.call(when, "Owner", "outcome/torch/%s/victim" % outcome, LineDefs.OUTCOMES["torch"][outcome]["victim"])
		if outcome == "done":
			for g in VoiceDefs.GROUPS:
				add.call(when, "Owner, " + PopulationDefs.label(g), "voice/%s/victim/torch" % g, VoiceDefs.GROUPS[g]["victim"]["torch"])
	return o


## How many lines there are, in any LineDefs table or part of one.
static func count(at: Variant = null) -> int:
	if at == null:
		at = [LineDefs.GREET, LineDefs.BUSINESS, LineDefs.ACCEPT, LineDefs.OUTCOMES, LineDefs.RIVALS, LineDefs.POLICE, LineDefs.NEGLECT, VoiceDefs.GROUPS, VoiceDefs.REACT, VoiceDefs.ROLE_REACT, VoiceDefs.DOING]
	if at is String:
		return 1
	var n := 0
	for v in (at.values() if at is Dictionary else at):
		n += count(v)
	return n


static func _said(lines: Array) -> String:
	if lines.is_empty():
		return MISSING
	return "<br>".join(lines.map(func(l): return l.trim_prefix("~") + (" *(born abroad)*" if l.begins_with("~") else "")))


static func _action(id: String) -> String:
	return {"any": "Any order", "money": "Any money move"}.get(id, ActionCatalog.action_name(id))


static func _words(id: String) -> String:
	return id.replace("_", " ")
