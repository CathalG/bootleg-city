extends Node
## Headless check of the character lines (LineDefs / Dialogue / SpeakerPane).
## Run: godot --headless --path . res://tests/test_dialogue.tscn

const Glossary := preload("res://tools/make_glossary.gd")
const ORDERS := ["intimidate", "assault", "trash", "torch", "kill", "raid", "takeover", "scout", "fortify", "patrol", "open_business", "open_racket", "upgrade", "donate", "bribe"]

var failures := 0
var finished := 0              ## sections that ran to the end (a script error stops one short)


func _ready() -> void:
	GameState.reset_new_game(1925)
	_words()
	_greetings()
	_week()
	_every_outcome()
	_pane()
	var saved := FileAccess.get_file_as_string(Glossary.PATH).replace("\r", "")
	_expect(saved == Glossary.build(), "docs/GLOSSARY.md is up to date (else run tools/make_glossary.tscn)")
	_expect(finished == 5, "every section ran to the end")
	print("\nALL DIALOGUE CHECKS PASSED" if failures == 0 else "\n%d DIALOGUE CHECKS FAILED" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	failures += int(not ok)


func _me() -> GangData:
	return GameState.get_player()


func _good(l: Dictionary) -> bool:
	return not l.is_empty() and l["text"] != "" and not "{" in l["text"] and l["name"] != "" and l["face"] != null and LineDefs.MOODS.has(l["mood"])


## Nothing is missing from the tables.
func _words() -> void:
	for id in ActionCatalog.ACTIONS:
		_expect(LineDefs.ACCEPT.has(id) and LineDefs.OUTCOMES.has(id), "%s has words for taking it on and for how it went" % id)
	for key in Business.EconType.keys():
		_expect(LineDefs.BUSINESS.has(key) or key in ["RESIDENCE", "CHURCH", "POLICE_STATION"], "%s owners have a greeting" % key)
	for id in ActionCatalog.DONATIONS:
		_expect(LineDefs.STOCK.has(id) and LineDefs.OUTCOMES["donate"]["done"].has(id), "%s says thank you" % id)
	for id in ActionCatalog.BRIBES:
		_expect(ActionCatalog.BRIBES[id].get("locked", false) or LineDefs.OUTCOMES["bribe"]["done"].has(id), "the sergeant answers to %s" % id)
	finished += 1


func _greetings() -> void:
	var roll := GameState.rng.state
	var silent := 0
	var roles := {}
	for p: Person in GameState.population.people.slice(0, 1500):
		silent += int(not _good(Dialogue.greeting(p)))
		roles[Dialogue.role_of(p, Dialogue.business_of(p))] = true
	_expect(silent == 0, "everyone has something to say (%d silent; met %s)" % [silent, ", ".join(roles.keys())])
	var lot := _lot(func(b): return b.status == Business.Status.NEUTRAL and not b.is_residence() and b.econ_type != Business.EconType.CHURCH)
	var b: Business = lot[0].businesses[lot[1]]
	var owner := GameState.population.owner_of(b.business_id)
	_expect(Dialogue.greeting(owner, b)["key"].begins_with("business/"), "a neutral owner talks shop")
	_expect(Dialogue.greeting(owner, b)["key"] == Dialogue.greeting(owner, b)["key"], "and says the same thing all week")
	owner.traits = [] as Array[String]
	owner.attributes["nerve"] = 3
	lot[0].fear[_me().gang_id] = 0.8
	_expect(Dialogue.mood_of(owner, b) == "afraid", "a feared boss meets frightened owners")
	owner.attributes["nerve"] = 9
	_expect(Dialogue.mood_of(owner, b) == "aggressive", "but the bold ones bite back")
	lot[0].goodwill[_me().gang_id] = 1.0
	_expect(Dialogue.mood_of(owner, b) == "respectful", "goodwill turns them round")
	lot[0].goodwill.clear()
	lot[0].fear.clear()
	b.status = Business.Status.RESISTING
	b.resisting_against_gang_id = _me().gang_id
	b.resistance = 0.9
	_expect(Dialogue.greeting(owner, b)["key"].begins_with("greet/holdout/aggressive"), "a holdout is hostile")
	b.status = Business.Status.NEUTRAL
	b.resisting_against_gang_id = ""
	var home := Dialogue.speaker_for(_unowned_home())
	_expect(home != null and _good(Dialogue.greeting(home, _unowned_home())), "a tenant answers where there's no landlord")
	_expect(_good(Dialogue.boss_greeting()), "Francie talks to himself")
	var cap := _me().crews[0].captain.person()
	_expect(Dialogue.greeting(cap)["key"] != Dialogue.greeting(cap)["key"], "a captain doesn't repeat himself")
	_expect(GameState.rng.state == roll, "talking never touches the game's dice")
	finished += 1


## A real week: the facts reach last_results and turn into lines.
func _week() -> void:
	var me := _me()
	me.cash = 20000
	me.active_crew().vehicles = {CrewDefs.VEHICLES.keys().back(): 1}      ## enough shops in reach for one order each
	var reach := CrewSystem.reachable_blocks(me, me.active_crew())
	var picks: Array = []
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			if picks.size() < 2 and TurnManager.extort_valid(block, i, me.gang_id, reach):
				picks.append({"block_id": block.block_id, "slot": i})
	me.active_crew().actions_left = 20
	TurnManager.queue_order({"type": "extort", "targets": picks, "block_id": picks[0]["block_id"], "cost": 1, "crew_id": ""})
	var taken := {}            ## one order a building, so none spoils another
	for p in picks:
		taken[[p["block_id"], p["slot"]]] = true
	for id in ORDERS:
		var o := {"type": "act", "action": id, "block_id": picks[0]["block_id"], "crew_id": "", "mode": "loud"}
		if id == "patrol":
			o["path"] = [picks[0]["block_id"]]
		elif id in ["donate", "bribe"]:
			o["option"] = "church" if id == "donate" else "grease"
		else:
			for bid in reach:
				for i in GameState.grid.blocks[bid].businesses.size():
					if not o.has("slot") and not taken.has([bid, i]) and ActionSystem.business_problem(id, GameState.grid.blocks[bid], i, me) == "":
						o["block_id"] = bid
						o["slot"] = i
			if not id in ["fortify", "upgrade", "open_racket"]:
				taken[[o["block_id"], o["slot"]]] = true
		if id == "open_racket":
			o["option"] = "speakeasy"
		_expect(TurnManager.queue_order(o), "%s ordered" % id)
		_expect(_good(Dialogue.accepted(TurnManager.pending_orders.back())), "%s taken on" % id)
	var n := TurnManager.pending_orders.size()
	TurnManager.end_turn()
	for r in TurnManager.last_results.slice(0, n):
		var lines := Dialogue.scene(r)
		_expect(not lines.is_empty() and lines.all(_good), "%s, %s: %s" % [r.get("action", "?"), r.get("outcome", "?"), " / ".join(lines.map(func(l): return l["text"]))])
	_expect(TurnManager.last_results[0]["targets"].size() == picks.size(), "extortion reports every shop")
	_expect(TurnManager.last_results.slice(n).all(func(r): return r.get("rival_id", "") == me.gang_id or Dialogue.scene(r).is_empty()), "nobody speaks for the rivals' other business")
	finished += 1


## Every outcome in the tables can be spoken by both sides.
func _every_outcome() -> void:
	var lot := _lot(func(b): return b.status == Business.Status.NEUTRAL and not b.is_residence())
	var b: Business = lot[0].businesses[lot[1]]
	var owner := GameState.population.owner_of(b.business_id)
	var bad: Array = []
	for action in LineDefs.OUTCOMES:
		if action in ["any", "money"]:
			continue
		for outcome in LineDefs.OUTCOMES[action].keys() + ["called_off"]:
			var r := {"gang_id": _me().gang_id, "action": action, "outcome": outcome, "block_id": lot[0].block_id, "slot": lot[1], "option": "church" if action == "donate" else "grease",
				"person_id": _me().crews[0].captain.person_id, "victim_id": owner.id, "targets": [{"block_id": lot[0].block_id, "slot": lot[1], "person_id": owner.id, "outcome": outcome}]}
			var lines := Dialogue.scene(r)
			var sides: int = 1 if outcome == "called_off" else LineDefs.OUTCOMES[action][outcome].size()
			if action in ["donate", "bribe"]:
				sides = mini(sides, 2)
			if lines.size() != sides or not lines.all(_good):
				bad.append("%s/%s" % [action, outcome])
	_expect(bad.is_empty(), "every outcome is spoken %s" % [bad])
	for action in LineDefs.RIVALS:
		for outcome in LineDefs.RIVALS[action]:
			var lines := Dialogue.scene({"gang_id": "ai_0", "rival_id": _me().gang_id, "action": action, "outcome": outcome, "block_id": lot[0].block_id, "slot": lot[1], "ok": true})
			_expect(lines.size() == LineDefs.RIVALS[action][outcome].size() and lines.all(_good), "a rival's move: %s, %s" % [action, outcome])
	for kind in LineDefs.POLICE:
		_expect(Dialogue.scene({"gang_id": _me().gang_id, "action": "police", "outcome": kind, "people": [owner.id] if kind == "arrested" else []}).size() == LineDefs.POLICE[kind].size(), "police: " + kind)
	finished += 1


func _pane() -> void:
	var pane := SpeakerPane.new()
	add_child(pane)
	var done := [false]
	pane.finished.connect(func(): done[0] = true)
	var l := Dialogue.boss_greeting()
	pane.say(l)
	_expect(pane.visible and not pane.is_playing(), "the pane shows a line")
	pane.play([l, {}, Dialogue.boss_greeting()])
	pane.next()
	_expect(pane.visible and pane.line["key"] != l["key"] and not done[0], "it moves through a scene")
	pane.next()
	_expect(not pane.visible and done[0], "and closes after the last line")
	pane.say({})
	_expect(not pane.visible, "nothing to say, nothing shown")
	finished += 1


func _lot(fits: Callable) -> Array:
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			if fits.call(block.businesses[i]) and GameState.population.owner_of(block.businesses[i].business_id) != null:
				return [block, i]
	return []



func _unowned_home() -> Business:
	for block: Block in GameState.grid.blocks.values():
		for b in block.businesses:
			if b.is_residence() and GameState.population.owner_of(b.business_id) == null:
				return b
	return null
