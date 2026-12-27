extends Control
class_name WeekNote
## How the outfit did last week, in pen on a sheet of ruled notepaper: money,
## shops and heat, then every job with a tick or a cross, then what to aim for.

const SIZE := Vector2(500, 830)
const LINE := 38.0                 ## between the ruled lines
const TOP := 104.0                 ## the first of them
const LEFT := 40.0
const JOBS := 9
const RAID_TROUBLE := {"failed": "shotgun", "police": "police came", "rivals": "rival gang", "neighbours": "street rose", "empty": "empty till"}
const PEN := Color("#23304f")
const RED := Color("#a3271b")
const GREEN := Color("#2c6b43")

var _rows: Array = []              ## [text, value, colour, mark] mark: 1 tick, -1 cross, 0 none


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## result: main.gd's {week, cash, businesses, blocks, heat, results}.
func put(result: Dictionary) -> void:
	var me := GameState.get_player()
	var held := 0
	for block: Block in GameState.grid.blocks.values():
		held += block.businesses.filter(func(b): return b.is_controlled_by(me.gang_id)).size()
	var heat := int(round(result["heat"]))
	_rows = [
		["Week %d" % result["week"], "", PEN, 0],
		["Money", "%s  (%s)" % [HudStyle.signed_money(result["cash"]), HudStyle.money(me.cash)], GREEN if result["cash"] >= 0 else RED, 0],
		["Shops", "%s  (%d)" % [_change(result["businesses"]), held], _ink(result["businesses"]), 0],
		["Heat", "%s  (%d)" % [_change(heat), int(round(me.heat))], _ink(-heat), 0],
	]
	if result["blocks"] != 0:
		_rows.append(["Whole blocks", "%+d" % result["blocks"], _ink(result["blocks"]), 0])
	_rows.append(["", "", PEN, 0])
	var done := jobs(result["results"])
	if done.is_empty():
		_rows.append(["No jobs. A quiet one.", "", PEN, 0])
	var fit := done.size() if done.size() <= JOBS else JOBS - 1
	for j in done.slice(0, fit):
		_rows.append([j["text"], "", PEN, 1 if j["ok"] else -1])
	if done.size() > fit:
		_rows.append(["and %d more" % (done.size() - fit), "", PEN, 0])
	if me.is_eliminated:
		queue_redraw()
		return
	if HeatSystem.stage(me.heat) == 2:
		_rows.append(["", "", PEN, 0])
		_rows.append(["At %d they come for me" % int(ActionDefs.HEAT_HIGH_THRESHOLD), "", RED, 0])
	var g := Goals.pinned()
	_rows.append(["", "", PEN, 0])
	_rows.append(["Next: %s" % g["title"], "", RED, 0])
	_rows.append(["%d of %d so far" % [g["have"], g["need"]], "", RED, 0])
	queue_redraw()


static func _change(n: int) -> String:
	return "same" if n == 0 else "%+d" % n


static func _ink(change: int) -> Color:
	return PEN if change == 0 else (GREEN if change > 0 else RED)


## Your week in a few words each: [{text, ok}]. Bad news comes first.
static func jobs(results: Array) -> Array:
	var bad: Array = []
	var out: Array = []
	for r in results:
		var b := Dialogue._business(r["block_id"], r.get("slot", -1))
		var place := b.display_name if b != null else ""
		if r["gang_id"] != GameState.player_gang_id:
			if r.get("rival_id", "") == GameState.player_gang_id:
				bad.append({"text": "%s %s" % ["Lost" if r["ok"] else "Held", place], "ok": not r["ok"]})
			continue
		var action: String = r.get("action", "")
		var outcome: String = r.get("outcome", "")
		var text := ""
		match action:
			"police":
				text = {"indicted": "We're indicted", "raided": "Police closed a place"}.get(outcome, "")
				if text == "":
					text = "Arrested: %s" % ", ".join(r.get("people", []).map(func(id): return Dialogue._person(id).last_name))
				bad.append({"text": text, "ok": false})
				continue
			"neglect":
				bad.append({"text": "%s: %s" % ["Slipping" if outcome == "slipping" else "Nearly gone", RacketDefs.racket_name(b.racket_id).to_lower()], "ok": false})
				continue
			"extort":
				var all: Array = r["targets"]
				if all.size() == 1:
					var t := Dialogue._business(all[0]["block_id"], all[0]["slot"])
					text = "%s %s" % [t.display_name, "pays" if all[0]["outcome"] == "paid" else "won't pay"]
				else:
					text = "Extort: %d of %d pay" % [all.filter(func(t): return t["outcome"] == "paid").size(), all.size()]
			"kill", "assault", "intimidate":
				var who := Dialogue._person(r.get("victim_id", -1))
				text = "%s %s" % [ActionCatalog.action_name(action), who.full_name() if who != null else place]
			"donate":
				text = "Gift: %s" % ActionCatalog.DONATIONS.get(r.get("option", ""), {}).get("name", "").to_lower()
			"bribe":
				text = "Paid off the police"
			"event":
				if r["text"] == "":
					continue
				text = r["text"]
			"patrol":
				text = "Patrol"
			"open_business":
				text = "Buy %s" % place
			"open_racket":
				text = "Racket: %s" % RacketDefs.racket_name(r.get("option", "")).to_lower()
			"":
				text = r["text"].trim_prefix("You: ")
			_:
				text = "%s %s" % [ActionCatalog.action_name(action), place]
		if outcome in ["called_off", "broke"]:
			text += {"called_off": " (called off)", "broke": " (no money)"}[outcome]
		elif action == "raid" and RAID_TROUBLE.has(outcome):
			text += " (%s)" % RAID_TROUBLE[outcome]
		out.append({"text": text, "ok": r["ok"]})
	return bad + out


func _draw() -> void:
	var page := Rect2(Vector2.ZERO, SIZE)
	var paper := Color("#f0e8d0")
	draw_style_box(HudStyle.card_box(paper, paper.darkened(0.2), 1, 16), page)
	draw_texture_rect(HudStyle.paper_texture(paper, false, false), page.grow(-1), true)
	var y := TOP
	while y < SIZE.y - 16:
		draw_line(Vector2(6, y), Vector2(SIZE.x - 6, y), Color(0.35, 0.47, 0.62, 0.35), 1.5)
		y += LINE
	var pen := Deco.handwriting()
	for i in _rows.size():
		var row: Array = _rows[i]
		var at := Vector2(LEFT, TOP + i * LINE - 8)
		if i == 0:
			draw_string(pen, at + Vector2(0, -4), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 44, PEN)
			draw_line(Vector2(LEFT - 4, TOP - 2), Vector2(LEFT + pen.get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x + 14, TOP - 6), PEN, 3.0, true)
			continue
		var x := LEFT
		if row[3] != 0:
			_mark(at + Vector2(9, -9), row[3] > 0)
			x += 36
		var room := SIZE.x - x - 22
		if row[1] != "":
			draw_string(pen, at, row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 27, PEN)
			draw_string(pen, Vector2(LEFT + 118, at.y), row[1], HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - LEFT - 134, 27, row[2])
			continue
		var px := 27                 ## write smaller to get a long name in
		while px > 17 and pen.get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
		draw_string(pen, Vector2(x, at.y), row[0], HORIZONTAL_ALIGNMENT_LEFT, room, px, row[2])


func _mark(c: Vector2, tick: bool) -> void:
	if tick:
		draw_polyline(PackedVector2Array([c + Vector2(-9, 0), c + Vector2(-3, 8), c + Vector2(12, -12)]), GREEN, 3.5, true)
	else:
		draw_line(c + Vector2(-8, -9), c + Vector2(9, 8), RED, 3.5, true)
		draw_line(c + Vector2(9, -9), c + Vector2(-8, 9), RED, 3.5, true)
