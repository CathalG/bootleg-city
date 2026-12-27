extends Control
class_name DetailPane
## The paper pane down the right side: one page about whatever is picked, with
## three folder tabs against the map (Details, People, Businesses). Names on a
## page can be pressed to follow them; Back returns.
##
## A page is a Dictionary: {kind, ...}. Kinds: idle, lot (block, slot),
## person (id), crew (index), boss, order (index), influence, heat, cash,
## goals, week, rivals, menu.
## The pane reads the game state and draws it. Anything that changes the game
## or the map goes out through the signals; main.gd calls refresh() after.

signal paper_wanted                    ## last week's newspaper, again
signal opened(page: Dictionary, go_there: bool)     ## a new page; go_there: false when it was picked on the map itself
signal hover_lot(block_id: String, slot: int)       ## "" clears
signal cancel_order(index: int)
signal changed                                      ## something here changed the game
signal notice(message: String)
signal gear_wanted                                  ## open the weapons, cars and thugs ledger
signal menu_action(id: String)

const TABS := [["details", "Details"], ["people", "People"], ["businesses", "Businesses"]]
const PAD := 24
const PIC := 144.0
const ROW_PIC := 66.0

var city_view: IsoCityView
var page := {"kind": "idle"}
var tab := "details"
## Last week: {week, cash, businesses, blocks, heat, results: [{gang_id, text, block_id, ok}]}.
var last_week := {}

var _trail: Array = []
var _tabs := {}
var _scroll: ScrollContainer
var _col: VBoxContainer
var _popup: PopupMenu
var _popup_calls: Array = []
var _unfolded := {}            ## fold-out title -> open
var _lots := {}                ## business_id -> [block, slot]
var _hire_crew: Crew           ## who the People tab hires into
var _hire_hits: Array = []     ## its Hire buttons, in pool order


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := Panel.new()
	var paper := Deco.box(Deco.PAPER)
	paper.border_color = Deco.BRASS
	paper.border_width_left = 3
	bg.add_theme_stylebox_override("panel", paper)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_left = 3
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top"]:
		margin.add_theme_constant_override("margin_" + side, PAD)
	margin.add_theme_constant_override("margin_bottom", 40)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(margin)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 6)
	margin.add_child(_col)

	var y := 128.0
	for t in TABS:
		var b := SideTab.new(t[1])
		b.position = Vector2(-SideTab.W, y)
		y += b.size.y + 8.0
		var id: String = t[0]
		b.pressed.connect(func(): open_tab(id))
		add_child(b)
		_tabs[id] = b

	_popup = PopupMenu.new()
	_popup.id_pressed.connect(func(i): _popup_calls[i].call())
	add_child(_popup)


# ---------------------------------------------------------------- going places

## Open a page picked on the bars, or on the map (then the camera stays put).
func open(p: Dictionary, from_map := false) -> void:
	_trail.clear()
	_go_to(p, not from_map)


## Follow a name on the current page.
func follow(p: Dictionary) -> void:
	if tab == "details":
		_trail.append(page)
	else:
		_trail.clear()
	_go_to(p, true)


func back() -> void:
	if not _trail.is_empty():
		_go_to(_trail.pop_back(), true)


func open_tab(id: String) -> void:
	tab = id
	_scroll.scroll_vertical = 0
	refresh()


func next_tab() -> void:
	var ids := TABS.map(func(t): return t[0])
	open_tab(ids[(ids.find(tab) + 1) % ids.size()])


func _go_to(p: Dictionary, go_there: bool) -> void:
	page = p
	tab = "details"
	_unfolded.clear()
	_scroll.scroll_vertical = 0
	opened.emit(p, go_there)       ## main.gd refreshes the screen, this pane with it


func refresh() -> void:
	if not is_inside_tree():
		return
	for id in _tabs:
		_tabs[id].on = id == tab
	var keep := _scroll.scroll_vertical
	Deco.clear(_col)
	_hire_hits.clear()
	match tab:
		"people":
			_people_tab()
		"businesses":
			_businesses_tab()
		_:
			if not _still_there(page):
				page = {"kind": "idle"}
			if not _trail.is_empty():
				_col.add_child(_text_button("Back", back))
			call("_page_" + page["kind"])
	_scroll.set_deferred("scroll_vertical", keep)


## False once the order was cancelled, the crew disbanded, and so on.
func _still_there(p: Dictionary) -> bool:
	match p["kind"]:
		"order": return p["index"] < TurnManager.pending_orders.size()
		"crew": return p["index"] < GameState.get_player().crews.size()
	return true


# ---------------------------------------------------------------- pieces

func _h2(text: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	_col.add_child(gap)
	_col.add_child(Deco.label(text, 23, Deco.DARK, Deco.bold(), true))


func _p(bbcode: String) -> void:
	_col.add_child(_rich(bbcode))


func _rich(bbcode: String) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.text = bbcode
	return r


## The top of a page: picture, name in poster lettering, a few lines, a tag.
func _head(tex: Texture2D, kind: String, name: String, lines: Array, tag := "", tag_colour := Deco.FADED) -> void:
	var row := Deco.hbox(18)
	row.add_child(Deco.Picture.new(tex, kind, PIC, 6.0))
	var v := Deco.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Deco.label(name, 30, Deco.DARK, Deco.title(), true))
	for l in lines:
		if l != "":
			v.add_child(Deco.label(l, 22, Deco.DARK, null, true))
	if tag != "":
		var chip := PanelContainer.new()
		var s := Deco.box(tag_colour, Color.TRANSPARENT, 0, 4, 3)
		s.content_margin_left = 11
		s.content_margin_right = 11
		chip.add_theme_stylebox_override("panel", s)
		chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		chip.add_child(Deco.label(tag, 20, Color.WHITE, Deco.bold()))
		v.add_child(chip)
	row.add_child(v)
	_col.add_child(row)


## The back room's picture beside the racket's name and what it takes in.
func _racket_head(b: Business, block: Block) -> void:
	var r := RacketDefs.get_def(b.racket_id)
	var row := Deco.hbox(18)
	row.add_child(Deco.Picture.new(RacketDefs.picture(b.racket_id), "scene", PIC, 6.0))
	var v := Deco.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Deco.label(r["name"], 26, Deco.DARK, Deco.title(), true))
	v.add_child(Deco.label("Takes in", 20, Deco.FADED))
	v.add_child(Deco.label("%s a week" % HudStyle.money(RacketDefs.weekly_income(b, block, GameState.grid)), 28, Deco.GREEN_INK, Deco.bold(), true))
	v.add_child(Deco.label("%.1f heat a week" % r.get("heat", 0.0), 20, Deco.RED_INK))
	row.add_child(v)
	_col.add_child(row)


## Labelled bars: [[name, 0-1, value text, colour], ...]
func _bars(rows: Array) -> void:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 4)
	for r in rows:
		g.add_child(Deco.label(r[0], 22, Deco.DARK))
		var m := Deco.Meter.new(r[1], r[3] if r.size() > 3 else Deco.DARK, Color("#c3ab77"))
		m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(m)
		var v := Deco.label(r[2], 22, Deco.DARK, Deco.bold())
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g.add_child(v)
	_col.add_child(g)


## A line you can press: picture, name, a note, and pips at the end.
func _row(tex: Texture2D, kind: String, name: String, note: String, cb: Callable, pips: Array = [], into: Control = null) -> Deco.Hit:
	var h := Deco.hbox(14)
	h.add_child(Deco.Picture.new(tex, kind, ROW_PIC))
	var v := Deco.vbox(-4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(Deco.label(name, 23, Deco.DARK, Deco.bold(), true))
	if note != "":
		v.add_child(Deco.label(note, 20, Deco.FADED, null, true))
	h.add_child(v)
	for p in pips:
		h.add_child(p)
	var normal := Deco.box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 6, 5)
	var hover := Deco.box(Color(0, 0, 0, 0.08), Color.TRANSPARENT, 0, 6, 5)
	var b := Deco.Hit.new(h, normal, hover)
	if cb.is_valid():
		b.pressed.connect(cb)
	else:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(into if into != null else _col).add_child(b)
	return b


func _text_button(text: String, cb: Callable) -> Deco.Hit:
	var b := Deco.Hit.new(Deco.label(text, 22, Deco.FADED, Deco.bold()), Deco.box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 5, 4), Deco.box(Color(0, 0, 0, 0.08), Color.TRANSPARENT, 0, 5, 4))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(cb)
	return b


func _buttons(items: Array) -> void:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	for b in items:
		f.add_child(b)
	_col.add_child(f)


## A fold-out; `build` adds its contents to the page and runs only when open.
func _fold(title: String, build: Callable) -> void:
	var open_now: bool = _unfolded.get(title, false)
	_col.add_child(HSeparator.new())
	_col.add_child(_text_button(("▾  " if open_now else "▸  ") + title, func():
		_unfolded[title] = not open_now
		refresh()))
	if open_now:
		build.call()


func _lot_row(block: Block, slot: int, note := "", into: Control = null) -> void:
	var b: Business = block.businesses[slot]
	var r := _row(city_view.building_texture(b), "building", b.display_name, note if note != "" else kind_name(b),
			func(): follow({"kind": "lot", "block": block, "slot": slot}), [], into)
	r.hovered.connect(func(on): hover_lot.emit(block.block_id if on else "", slot if on else -1))


func _person_row(p: Person, note := "", numbers := false) -> void:
	var mine := CrewSystem.find_gangster(GameState.get_player(), p.id) != null
	var pips: Array = []
	if numbers:
		for n in [p.muscle(), p.talk(), p.grit()]:
			pips.append(Deco.Pip.new(str(n), null, n >= 8))
		for i in _orders_of(p.id):
			pips.append(Deco.Pip.new("", Deco.order_icon(TurnManager.pending_orders[i])))
	_row(Portraits.of(p, mine), "portrait", p.full_name(), note if note != "" else p.occupation, func(): follow({"kind": "person", "id": p.id}), pips)


func _order_row(index: int, note := "") -> void:
	var o: Dictionary = TurnManager.pending_orders[index]
	_row(Deco.order_icon(o), "icon", ActionCatalog.action_name(order_id(o)), note if note != "" else _sent_name(o), func(): follow({"kind": "order", "index": index}))


func _menu(items: Array) -> void:
	_popup.clear()
	_popup_calls.clear()
	for i in items.size():
		_popup.add_item(items[i]["label"], i)
		_popup_calls.append(items[i]["cb"])
	_popup.reset_size()
	_popup.position = Vector2i(get_viewport().get_mouse_position())
	_popup.popup()


func _after(err: String) -> void:
	if err != "":
		notice.emit(err)
	changed.emit()


# ---------------------------------------------------------------- looking things up

static func order_id(o: Dictionary) -> String:
	return o.get("action", o.get("type", ""))


## [block, slot] an order points at, [] when it has none. Orders on a whole
## block give its first building.
static func order_lot(o: Dictionary) -> Array:
	var bid: String = o.get("block_id", "")
	var slot: int = o.get("slot", 0)
	if o.has("targets"):
		bid = o["targets"][0]["block_id"]
		slot = o["targets"][0]["slot"]
	var block: Block = GameState.grid.blocks.get(bid)
	if block == null or slot >= block.businesses.size():
		return []
	return [block, slot]


## "Torch Rafferty's Bar, after dark"
## Where an order goes: a building, a block, or how many of them.
static func order_target(o: Dictionary) -> String:
	if o.has("targets") and o["targets"].size() > 1:
		return "%d businesses" % o["targets"].size()
	if o.has("path"):
		return "%d block%s" % [o["path"].size(), "" if o["path"].size() == 1 else "s"]
	if o.has("slot") or o.has("targets"):
		var spot := order_lot(o)
		return spot[0].businesses[spot[1]].display_name
	return "Block %s" % o["block_id"].replace(",", "-")


static func order_line(o: Dictionary) -> String:
	var id := order_id(o)
	var t := ActionCatalog.action_name(id)
	var spot := order_lot(o)
	if o.has("targets") and o["targets"].size() > 1:
		t += ": %d businesses" % o["targets"].size()
	elif o.has("path"):
		t += ": %d blocks, starting at %s" % [o["path"].size(), o["path"][0].replace(",", "-")]
	elif id == "donate":
		t += ": %s, block %s" % [ActionCatalog.DONATIONS.get(o.get("option", ""), {}).get("name", "?").to_lower(), o["block_id"].replace(",", "-")]
	elif id == "bribe":
		t += ": %s, block %s" % [ActionCatalog.BRIBES.get(o.get("option", ""), {}).get("name", "?").to_lower(), o["block_id"].replace(",", "-")]
	elif not spot.is_empty():
		t += ": %s" % spot[0].businesses[spot[1]].display_name
	if id == "open_racket":
		t += ", %s" % RacketDefs.racket_name(o.get("option", "")).to_lower()
	elif id == "attack":
		t += ", %s" % ("take it" if o.get("option", "") == "take" else "destroy it")
	if ActionCatalog.uses_mode(id) and o.get("mode", "loud") == "quiet":
		t += ", after dark" if not ActionCatalog.is_money(id) else ", quietly"
	return t


static func kind_name(b: Business) -> String:
	if b.is_residence():
		return GameState.population.home_kind_by_business.get(b.business_id, "Residence")
	return "Headquarters" if b.econ_type == Business.EconType.OFFICE else BusinessDefs.display_name(b.econ_type)


## Whose it is, as a word for the tag, and the tag's colour.
static func standing(b: Business) -> Array:
	var me := GameState.player_gang_id
	var other: GangData = GameState.get_gang(b.owner_gang_id)
	var rival := other.display_name.trim_prefix("The ") if other != null else "a rival"
	if b.is_police():
		return ["The law", Deco.BLUE_INK]
	match b.status:
		Business.Status.PAYING:
			return ["Pays you", Deco.BLUE_INK] if b.owner_gang_id == me else ["Pays the %s" % rival, Deco.RED_INK]
		Business.Status.FRONT:
			return ["Yours", Color("#7a4d0c")] if b.owner_gang_id == me else ["%s front" % rival, Deco.RED_INK]
		Business.Status.RESISTING:
			return ["Refusing", Deco.RED_INK]
		Business.Status.DESTROYED:
			return ["Destroyed", Color("#4a3f38")]
	return ["Pays nobody", Color("#5b4a34")]


static func _nerve_word(resistance: float) -> String:
	return "Stubborn" if resistance > 0.6 else ("Wavering" if resistance > 0.35 else "Soft")


## What a business you hold brings in a week, its racket included.
static func weekly_take(b: Business, block: Block) -> int:
	var t := b.base_protection_revenue
	if b.damaged_until >= GameState.current_turn:
		t = int(t * 0.5)
	return t + (RacketDefs.weekly_income(b, block, GameState.grid) if b.racket_id != "" else 0)


func _sent_name(o: Dictionary) -> String:
	if TurnManager.is_money_order(o):
		return GameState.get_player().boss_name
	var g := CrewSystem.find_gangster(GameState.get_player(), o.get("gangster_id", -1))
	return g.full_name() if g != null else ""


func _orders_of(person_id: int) -> Array:
	var out: Array = []
	for i in TurnManager.pending_orders.size():
		if TurnManager.pending_orders[i].get("gangster_id", -1) == person_id:
			out.append(i)
	return out


func _orders_on(block: Block, slot: int) -> Array:
	var out: Array = []
	for i in TurnManager.pending_orders.size():
		var o: Dictionary = TurnManager.pending_orders[i]
		if o.has("targets"):
			for t in o["targets"]:
				if t["block_id"] == block.block_id and t["slot"] == slot:
					out.append(i)
		elif o.get("block_id", "") == block.block_id and (not o.has("slot") or o["slot"] == slot):
			out.append(i)
	return out


## Every business the player holds or is leaning on: {fronts, paying, holdouts}.
func _holdings() -> Dictionary:
	var me := GameState.player_gang_id
	var out := {"fronts": [], "paying": [], "holdouts": []}
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			var b: Business = block.businesses[i]
			if b.is_controlled_by(me):
				out["fronts" if b.is_front() else "paying"].append([block, i])
			elif b.status == Business.Status.RESISTING and b.resisting_against_gang_id == me:
				out["holdouts"].append([block, i])
	out["paying"].sort_custom(func(a, b): return _biz(a).base_protection_revenue > _biz(b).base_protection_revenue)
	out["holdouts"].sort_custom(func(a, b): return _biz(a).resistance < _biz(b).resistance)
	return out


static func _biz(lot: Array) -> Business:
	return lot[0].businesses[lot[1]]


func _locate(business_id: String) -> Array:
	if business_id == "":
		return []
	if not _lots.has(business_id):       ## (re)build: a new game makes a new grid
		_lots.clear()
		for block: Block in GameState.grid.blocks.values():
			for i in block.businesses.size():
				_lots[block.businesses[i].business_id] = [block, i]
	return _lots.get(business_id, [])


func _district(block_id: String) -> String:
	var hood := GameState.population.district_of(block_id)
	return PopulationDefs.district_name(hood) if hood != "" else ""


static func _cap(text: String) -> String:
	return text.substr(0, 1).to_upper() + text.substr(1)


# ---------------------------------------------------------------- pages: the city

func _page_idle() -> void:
	var me := GameState.get_player()
	_col.add_child(Deco.label("Bootleg City", 34, Deco.DARK, Deco.title()))
	_p("Click a building, or anyone on the street, to see who they are. Click a captain to give orders.")
	var tips: Array = []
	var held := _holdings()
	if not held["holdouts"].is_empty():
		tips.append([held["holdouts"][0], "Softest of the holdouts"])
	for lot in held["fronts"]:
		if _biz(lot).racket_id == "" and not RacketDefs.fitting(_biz(lot).econ_type).is_empty():
			tips.append([lot, "Room for a racket"])
			break
	for lot in held["fronts"]:
		if RacketGoals.is_ready(_biz(lot)):
			tips.append([lot, "Racket ready to upgrade"])
			break
	if not tips.is_empty() and me.active_crew() != null:
		_h2("%s thinks" % me.active_crew().captain.person().first_name)
		for t in tips:
			_lot_row(t[0][0], t[0][1], t[1])
	var g := Goals.pinned()
	_h2(g["title"])
	_bars([[_cap(g["unit"]), float(g["have"]) / g["need"], "%d of %d" % [g["have"], g["need"]], Deco.GREEN_INK]])
	if not last_week.is_empty():
		_buttons([Deco.big("What happened last week", func(): follow({"kind": "week"}), "", true)])


func _page_lot() -> void:
	var block: Block = page["block"]
	var slot: int = page["slot"]
	var b: Business = block.businesses[slot]
	var me := GameState.get_player()
	var mine := b.is_controlled_by(me.gang_id)
	var known := mine or b.is_scouted_by(me.gang_id, GameState.current_turn)
	var tag := standing(b)
	_head(city_view.building_texture(b), "building", b.display_name, [kind_name(b), _cap(_district(block.block_id))], tag[0], tag[1])
	if b.is_police():
		_station_part(b, block)
		return

	var ad := BusinessNames.ad(b)
	if ad != "" and b.status != Business.Status.DESTROYED:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Deco.box(Color("#f3cf55"), Color("#1d1608"), 1, 0, 14))
		var line := Deco.label(ad, 24, Color("#1d1608"), Deco.print_face(), true)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(line)
		_col.add_child(card)

	if b.status == Business.Status.DESTROYED:
		var weeks := b.turns_until_respawn(GameState.current_turn)
		_p("An empty lot. %s" % ("Somebody new moves in within %d week%s." % [weeks, "" if weeks == 1 else "s"] if weeks > 0 else "Somebody new is about to move in."))
	else:
		var rows := [["Takes in", b.gross_income / 1200.0, "%s a week" % HudStyle.money(b.gross_income), Deco.GREEN_INK]]
		if mine:
			rows.append(["Brings you", weekly_take(b, block) / 1200.0, "%s a week" % HudStyle.money(weekly_take(b, block)), Deco.BLUE_INK])
		else:
			if not b.is_front():
				rows.append(["Would pay", b.base_protection_revenue / 1200.0, "%s a week" % HudStyle.money(b.base_protection_revenue), Deco.BLUE_INK])
				rows.append(["Resistance", b.resistance, _nerve_word(b.resistance), Deco.RED_INK])
		if b.is_front():
			rows.append(["Garrison", float(b.garrison_strength) / ActionCatalog.FORTIFY_MAX_GARRISON, "%d men" % b.garrison_strength, Color("#7a4d0c")])
		_bars(rows)
	if b.damaged_until >= GameState.current_turn:
		_p("[b]Trashed.[/b] Takings are halved until week %d." % (b.damaged_until + 1))
	if b.upgrades.size() > 0:
		_p("Fitted out %d of %d times." % [b.upgrades.size(), ActionCatalog.UPGRADE_MAX])

	if b.racket_id != "" and known:
		_h2("In the back room")
		var r := RacketDefs.get_def(b.racket_id)
		_racket_head(b, block)
		_p(r.get("blurb", ""))
		if mine:
			var pair := RacketDefs.pairing_note(b, block, GameState.grid)
			if pair != "":
				_p(pair)
			_booze_runs(b)
			_racket_goals(b)
			var care := _care_note(b)
			if care != "":
				_p(care)
	elif mine and b.is_front():
		var fits := RacketDefs.pairing_note(b, block, GameState.grid)
		_h2("In the back room")
		_p(fits if fits != "" else "Empty.")
	if known and not mine:
		_h2("What your man saw")
		_p(ActionSystem.scout_report(b, me))

	var orders := _orders_on(block, slot)
	if not orders.is_empty():
		_h2("In the plan")
		for i in orders:
			_order_row(i)

	var owner := GameState.population.owner_of(b.business_id)
	if owner != null:
		_h2("Landlord" if b.is_residence() else "Owner")
		_person_row(owner, "%s, %d" % [owner.occupation, owner.age])
	_fold("Everyone here", func(): _p(GameState.population.describe_business(b.business_id)))
	_fold("The block", func(): _block_facts(block))


## Who runs a police station, who is on duty and what each of them is doing.
func _station_part(b: Business, block: Block) -> void:
	var pop := GameState.population
	var hour: float = city_view.citizens.hour
	var ids := pop.staff_of(b.business_id)
	_p("%d officers in three shifts, covering the %d blocks around it." % [ids.size(), pop.police.blocks_covered(b.business_id)])
	var captain := pop.police.captain_of(b.business_id)
	if captain != null:
		_h2("In charge")
		_person_row(captain, "%s, %d" % [captain.occupation, captain.age])
	var on := ids.filter(func(id): return pop.police.duty(id, hour) != "home" and (captain == null or id != captain.id))
	_h2("On duty now")
	for id in on:
		_person_row(pop.get_person(id), _cap(city_view.citizens.police_status(id)))
	_fold("Off duty", func():
		for id in ids:
			if pop.police.duty(id, hour) == "home":
				_person_row(pop.get_person(id), pop.get_person(id).occupation))
	_fold("The block", func(): _block_facts(block))


## How far a racket of yours is from its next level.
func _racket_goals(b: Business) -> void:
	_h2("Level %d of %d" % [b.racket_level, RacketGoals.MAX_LEVEL])
	if RacketGoals.is_top(b):
		_p("As big as it gets.")
		return
	_bars(RacketGoals.progress(b).map(func(g): return [g["name"], minf(1.0, float(g["have"]) / g["need"]), g["text"], Deco.GREEN_INK if g["done"] else Deco.BLUE_INK]))
	if RacketGoals.is_ready(b):
		_p("[b]Ready to upgrade[/b] for %s." % HudStyle.money(ActionSystem.upgrade_price(b)))
	else:
		_p("Meet any one of these to upgrade it." if RacketGoals.needed(b) == 1 else "Meet any %d of these to upgrade it." % RacketGoals.needed(b))


## How a racket of yours is being looked after ("" for the headquarters).
func _care_note(b: Business) -> String:
	if b.econ_type == Business.EconType.OFFICE:
		return ""
	var weeks := RacketCare.weeks_unseen(b, GameState.current_turn)
	var grip := RacketCare.grip(b)
	if grip < 1.0:
		return "[b]Neglected.[/b] Nobody has been by in %d weeks, so it earns %d%% of what it could. Any job on this block, or a patrol through it, puts it right." % [weeks, int(round(grip * 100.0))]
	return "Your men were here %s. It slips if nobody comes by for more than %d weeks. While it's looked after its territory spreads, further with each upgrade." % [
			"this week" if weeks == 0 else ("last week" if weeks == 1 else "%d weeks ago" % weeks), RacketCare.GRACE]


## The other end of this business's booze: who it supplies, or who supplies it.
func _booze_runs(b: Business) -> void:
	var book := Booze.ledger(b.owner_gang_id, GameState.grid)
	var here := Booze.entry_for(book, b)
	for run in book["runs"]:
		for ends in [["source", "place", "%s a week go here"], ["place", "source", "%s a week come from here"]]:
			if is_same(run[ends[0]], here):
				var other: Dictionary = run[ends[1]]
				_lot_row(other["block"], other["slot"], ends[2] % Booze.crates(run["crates"]))


func _block_facts(block: Block) -> void:
	var me := GameState.get_player()
	var held := 0
	for b in block.businesses:
		if b.is_controlled_by(me.gang_id):
			held += 1
	var crew := me.active_crew()
	var facts := ["You hold %d of %d here." % [held, block.businesses.filter(func(b): return not b.is_police()).size()]]
	if TerritorySystem.is_fully_controlled(block, me.gang_id):
		facts.append("The whole block is yours, so you can extort in the blocks beside it.")
	elif not CrewSystem.reachable_blocks(me, crew).has(block.block_id):
		facts.append("Too far to extort. Take a whole block next to it, or get the crew a car.")
	facts.append("A new squeeze meets trouble %d times in a hundred." % int(round(TerritorySystem.hostility_for(block, me, GameState.grid) * 100.0)))
	if TerritorySystem.holdout_hostility(block, GameState.grid) > 0.0:
		facts.append("Holdouts here or next door are giving the others ideas.")
	if TerritorySystem.distance_hostility(block, me.gang_id, GameState.grid) > 0.0:
		facts.append("It's a long way from your nearest racket, so fewer here fear your name.")
	var guard := ActionSystem.guard_for(block, me.gang_id)
	if guard > 0.0:
		facts.append("Your men are guarding it this week.")
	match me.bribe_tiers.get(block.block_id, 0):
		1: facts.append("The beat cops look away.")
		2: facts.append("The beat cops work for you.")
	var beat := GameState.population.police.on_beat(block.block_id, city_view.citizens.hour)
	if not beat.is_empty():
		facts.append("On this beat now: %s." % ", ".join(beat.map(func(id): return GameState.population.get_person(id).full_name())))
	_p(" ".join(facts))
	_bars([["Fear", block.fear.get(me.gang_id, 0.0), "%d" % int(round(block.fear.get(me.gang_id, 0.0) * 100)), Deco.FEAR_INK],
		["Goodwill", block.goodwill.get(me.gang_id, 0.0), "%d" % int(round(block.goodwill.get(me.gang_id, 0.0) * 100)), Deco.BLUE_INK]])
	for i in block.businesses.size():
		_lot_row(block, i, standing(block.businesses[i])[0])


# ---------------------------------------------------------------- pages: people

func _stat_bars(p: Person) -> void:
	_bars([["Muscle", p.muscle() / 10.0, str(p.muscle())], ["Talk", p.talk() / 10.0, str(p.talk())], ["Nerve", p.grit() / 10.0, str(p.grit())]])


func _every_skill(p: Person) -> void:
	var rows: Array = []
	for a in PersonCard.SHOWN_ATTRS:
		rows.append([a.capitalize(), p.attr(a) / 10.0, str(p.attr(a))])
	_bars(rows)


func _page_person() -> void:
	var p: Person = GameState.population.get_person(page["id"])
	if p == null:
		_page_idle()
		return
	var me := GameState.get_player()
	var g := CrewSystem.find_gangster(me, p.id)
	var role := p.occupation
	if g != null:
		role = "Captain" if g.is_captain else "Gangster"
	elif me.in_custody.has(p.id):
		role = "In a police cell"
	_head(Portraits.of(p, g != null), "portrait", p.full_name(), ["%s, %d" % [role, p.age], "%s a week" % HudStyle.money(g.wage) if g != null else ""],
			"Dead" if p.deceased else "", Color("#4a3f38"))
	_p(bio(p))
	_stat_bars(p)
	if g == null and p.is_business_owner:
		var r := GameState.population.extortion_resistance(p.id)
		_bars([["Under pressure", r, _nerve_word(r), Deco.RED_INK]])

	for i in me.recruit_pool.size():
		if me.recruit_pool[i]["person_id"] == p.id:
			_h2("Looking for work")
			_hire_buttons(i)
	if g != null:
		_gangster_part(p, g)

	var police := GameState.population.police
	if police.is_officer(p.id):
		var shift: Dictionary = PoliceForce.SHIFTS[police.officers[p.id]["shift"]]
		_h2("On the force")
		_p("Works the %s shift, %s. Right now: %s." % [shift["name"], shift["hours"], city_view.citizens.police_status(p.id)])

	var home := _locate(p.home_business_id)
	var work := _locate(p.job_business_id)
	if not work.is_empty() and g == null:
		_h2("Works at")
		_lot_row(work[0], work[1])
	if not home.is_empty():
		_h2("Lives at")
		_lot_row(home[0], home[1])
	var rel := GameState.population.relatives_of(p.id)
	var kin: Array = []
	if rel.get("spouse", -1) >= 0:
		kin.append([rel["spouse"], "Spouse"])
	for k in [["siblings", "Brother", "Sister"], ["parents", "Father", "Mother"], ["children", "Son", "Daughter"]]:
		for id in rel.get(k[0], []):
			kin.append([id, k[2] if GameState.population.get_person(id).gender == "F" else k[1]])
	if not kin.is_empty():
		_fold("Family", func():
			for k in kin.slice(0, 10):
				_person_row(GameState.population.get_person(k[0]), k[1]))
	_fold("Every skill", func(): _every_skill(p))


func _gangster_part(p: Person, g: Gangster) -> void:
	var me := GameState.get_player()
	var crew := CrewSystem.crew_of(me, p.id)
	var orders := _orders_of(p.id)
	if not orders.is_empty():
		_h2("This week")
		for i in orders:
			_order_row(i, order_line(TurnManager.pending_orders[i]))
	_h2("Crew")
	_crew_line(me.crews.find(crew))
	var acts: Array = []
	if not g.is_captain:
		acts.append(_afford(Deco.big("Make captain, %s" % HudStyle.money(CrewDefs.PROMOTE_COST), func(): _after(CrewSystem.promote(me, p.id)),
				"A crew of his own, and %s a week more." % HudStyle.money(CrewDefs.CAPTAIN_WAGE_BONUS)), CrewDefs.PROMOTE_COST))
		if me.crews.size() > 1:
			acts.append(Deco.big("Change crew", func():
				var items: Array = []
				for c in me.crews:
					if c != crew:
						var to: Crew = c
						items.append({"label": "To the %s" % c.display_name(), "cb": func(): _after(CrewSystem.move(me, p.id, to))})
				_menu(items), "", true))
	acts.append(Deco.big("Let go", func(): _after(CrewSystem.dismiss(me, p.id)), "Take him off the payroll.", true))
	_buttons(acts)
	_fold("History", func():
		if g.history.is_empty():
			_p("Nothing on his record with you yet.")
		for i in range(g.history.size() - 1, maxi(-1, g.history.size() - 11), -1):
			var h: Dictionary = g.history[i]
			_p("[b]Week %d[/b]  %s" % [h["turn"] + 1, h["text"]]))


func _afford(b: Deco.Hit, cost: int) -> Deco.Hit:
	b.disabled = GameState.get_player().cash < cost
	return b


func _hire_buttons(index: int) -> void:
	var me := GameState.get_player()
	var acts: Array = []
	for c in me.crews:
		var into: Crew = c
		acts.append(_afford(Deco.big("Hire into the %s, %s" % [c.display_name(), HudStyle.money(CrewDefs.HIRE_COST)],
				func(): _after(CrewSystem.hire(me, index, into)), "He can act this week. Then %s a week." % HudStyle.money(me.recruit_pool[index]["wage"])), CrewDefs.HIRE_COST))
	_buttons(acts)


## The crew the People tab hires into: the one last picked, else the first.
func _hiring_crew() -> Crew:
	var crews := GameState.get_player().crews
	return _hire_crew if crews.has(_hire_crew) else crews[0]


## With more than one crew: which one the Hire buttons below fill.
func _hire_into_line() -> void:
	_col.add_child(_text_button("Joining the %s  ▾" % _hiring_crew().display_name(), func():
		var items: Array = []
		for c in GameState.get_player().crews:
			var to: Crew = c
			items.append({"label": "The %s" % c.display_name(), "cb": func():
				_hire_crew = to
				refresh()})
		_menu(items)))


## One click takes on the candidate in the row above, lined up under his name.
func _hire_button(index: int) -> void:
	var me := GameState.get_player()
	var into := _hiring_crew()
	var b := Deco.small("Hire, %s" % HudStyle.money(CrewDefs.HIRE_COST), func(): _after(CrewSystem.hire(me, index, into)),
			"He joins the %s and can act this week. Then %s a week." % [into.display_name(), HudStyle.money(me.recruit_pool[index]["wage"])])
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", int(ROW_PIC) + 20)
	m.add_theme_constant_override("margin_bottom", 8)
	m.add_child(_afford(b, CrewDefs.HIRE_COST))
	_col.add_child(m)
	_hire_hits.append(b)


func _crew_line(index: int) -> void:
	var c: Crew = GameState.get_player().crews[index]
	_row(Portraits.of(c.captain.person(), true), "portrait", c.display_name(), "%d of %d actions left" % [c.actions_left, CrewSystem.max_actions(c)],
			func(): follow({"kind": "crew", "index": index}))


func _page_crew() -> void:
	var c: Crew = GameState.get_player().crews[page["index"]]
	var p := c.captain.person()
	var cars: Array = []
	for k in c.vehicles:
		cars.append(CrewDefs.VEHICLES[k]["name"] + (" x%d" % c.vehicles[k] if c.vehicles[k] > 1 else ""))
	_head(Portraits.of(p, true), "portrait", p.full_name(), ["Captain, %d" % p.age, "%d of %d actions left" % [c.actions_left, CrewSystem.max_actions(c)],
			", ".join(cars) if not cars.is_empty() else "On foot"])
	_stat_bars(p)
	_h2("%d gangster%s. Muscle, talk, nerve" % [c.members.size(), "" if c.members.size() == 1 else "s"])
	for g in c.members:
		_person_row(g.person(), _cap(g.person().best_role()), true)
	var guns: Array = []
	for k in c.weapons:
		if c.weapons[k] > 0:
			guns.append("%d %s" % [c.weapons[k], CrewDefs.WEAPONS[k]["name"].to_lower()])
	_h2("Carrying")
	_p((", ".join(guns) if not guns.is_empty() else "Bare hands") + (". %d hired thug%s this week." % [c.thugs, "" if c.thugs == 1 else "s"] if c.thugs > 0 else "."))
	_buttons([Deco.big("Weapons, cars and thugs", func(): gear_wanted.emit(), "Kit out your crews (P)")])
	_fold("More about %s" % p.first_name, func():
		_p(bio(p))
		_buttons([Deco.big("Open his file", func(): follow({"kind": "person", "id": p.id}), "", true)]))


func _page_boss() -> void:
	var me := GameState.get_player()
	var held := _holdings()
	var n: int = held["fronts"].size() + held["paying"].size()
	_head(Deco.boss_face(), "portrait", me.boss_name, ["You, 29", "Boss of %d gangster%s" % [CrewSystem.headcount(me), "" if CrewSystem.headcount(me) == 1 else "s"],
			"%d business%s" % [n, "" if n == 1 else "es"]])
	_p("Off the boat in January with one suitcase. He changes the subject when anyone asks why he left Dublin.")
	_h2("What only you can do")
	_p("Your men use up actions. Your money doesn't. Buy fronts, open rackets, donate and bribe from here.")
	_h2("Your people")
	for i in me.crews.size():
		_crew_line(i)
	var hq := Goals.headquarters()
	if not hq.is_empty():
		_h2("Headquarters")
		_lot_row(hq[0], hq[1])


# ---------------------------------------------------------------- pages: orders

func _page_order() -> void:
	var index: int = page["index"]
	var o: Dictionary = TurnManager.pending_orders[index]
	var me := GameState.get_player()
	var id := order_id(o)
	var money := TurnManager.is_money_order(o)
	var night: bool = o.get("mode", "loud") == "quiet"
	var spot := order_lot(o)
	var when := ""
	if ActionCatalog.uses_mode(id):
		when = ("Quietly" if night else "For all to see") if money else ("After dark" if night else "By day")
	_head(Deco.order_icon(o), "icon", ActionCatalog.action_name(id), [order_target(o), _choice(o), when])
	_p(ActionCatalog.get_def(id)["tip"])
	var rows: Array = []
	var heat := ActionSystem.order_heat(o, me)
	rows.append(["Heat", absf(heat) / 25.0, "%+d" % int(round(heat)) if absf(heat) >= 0.5 else "None", Deco.RED_INK if heat > 0.0 else Deco.BLUE_INK])
	var cost := ActionSystem.order_cost(o, me)
	if cost > 0:
		rows.append(["Cash", float(cost) / maxf(1.0, me.cash), HudStyle.money(cost), Deco.GREEN_INK])
	if not money:
		var sent := OrderDialog.people_going(o, TurnManager.order_crew(me, o))
		rows.append(["People", float(sent) / maxf(1.0, me.max_actions()), str(sent)])
		rows.append(["Actions", float(o.get("cost", 1)) / maxf(1.0, me.max_actions()), str(o.get("cost", 1))])
	_bars(rows)
	var acts: Array = []
	if ActionCatalog.uses_mode(id):
		var word := ("Give openly" if night else "Give quietly") if id == "donate" else ("Move to day" if night else "Move to night")
		acts.append(Deco.big(word, func():
			o["mode"] = "loud" if night else "quiet"
			changed.emit(), ActionCatalog.MODES["loud" if night else "quiet"]["tip"]))
	acts.append(Deco.big("Cancel order", func(): cancel_order.emit(index), "", true))
	_buttons(acts)

	var crew := TurnManager.order_crew(me, o)
	if crew != null:
		var g := CrewSystem.find_gangster(me, o.get("gangster_id", -1))
		if g != null:
			_h2("Led by")
			_person_row(g.person(), "Fit for the job: %.0f of 10" % CrewSystem.fit_for(g, TurnManager.order_key(o)))
		if crew.headcount() > 1:
			_fold("Send someone else", func():
				var key := TurnManager.order_key(o)
				var men := crew.people()
				men.sort_custom(func(a, b): return CrewSystem.fit_for(a, key) > CrewSystem.fit_for(b, key))
				for m in men:
					if m.person_id == o.get("gangster_id", -1):
						continue
					var busy := _orders_of(m.person_id).size()
					var pid := m.person_id
					_row(Portraits.of(m.person(), true), "portrait", m.full_name(), "Fit %.0f of 10%s" % [CrewSystem.fit_for(m, key), ", busy" if busy > 0 else ""],
						func():
							o["gangster_id"] = pid
							_unfolded.clear()
							changed.emit()))
	else:
		_h2("Paid by")
		_row(Deco.boss_face(), "portrait", me.boss_name, "Costs no actions", func(): follow({"kind": "boss"}))

	if o.has("targets"):
		_h2("Targets")
		for t in o["targets"]:
			_lot_row(GameState.grid.blocks[t["block_id"]], t["slot"])
	elif o.has("slot"):
		_h2("Target")
		_lot_row(spot[0], spot[1])


## The sub-choice made for an order: which racket, donation, bribe.
static func _choice(o: Dictionary) -> String:
	var opt: String = o.get("option", "")
	match order_id(o):
		"open_racket": return RacketDefs.racket_name(opt)
		"donate": return ActionCatalog.DONATIONS.get(opt, {}).get("name", "")
		"bribe": return ActionCatalog.BRIBES.get(opt, {}).get("name", "")
		"attack": return "Take it over" if opt == "take" else "Destroy it"
	return ""


# ---------------------------------------------------------------- pages: the top bar

## A line in a short table of steps; the current one stands out.
func _step(key: String, text: String, now: bool, reached: bool) -> void:
	var h := Deco.hbox(14)
	var ink := Deco.DARK if reached else Deco.FADED
	var k := Deco.label(key, 22, ink, Deco.bold())
	k.custom_minimum_size.x = 86
	h.add_child(k)
	h.add_child(Deco.label(text, 21, ink, Deco.bold() if now else null, true))
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", Deco.box(Deco.PAPER_LO if now else Color.TRANSPARENT, Color.TRANSPARENT, 0, 4, 8))
	c.add_child(h)
	_col.add_child(c)


func _page_influence() -> void:
	var me := GameState.get_player()
	var v := CrewSystem.influence(me)
	var t := InfluenceDefs.tier_of(v)
	_col.add_child(Deco.label("Influence %d" % v, 34, Deco.DARK, Deco.title()))
	_p("What you hold, plus how much the city fears you and likes you. Either one works, though people would sooner work for a man they like.")
	_bars([["Fear", me.reputation, str(int(round(me.reputation * 100))), Deco.FEAR_INK], ["Popularity", me.popularity, str(int(round(me.popularity * 100))), Deco.BLUE_INK]])
	if t < InfluenceDefs.TIERS.size() - 1:
		_h2("%d more to reach %s" % [InfluenceDefs.TIERS[t + 1]["at"] - v, InfluenceDefs.TIERS[t + 1]["name"]])
	else:
		_h2("Top of the city")
	for i in InfluenceDefs.TIERS.size():
		_step(InfluenceDefs.TIERS[i]["name"], InfluenceDefs.TIERS[i]["note"], i == t, i <= t)
	_p("The more influence you have, the more men ask you for work, and the better they are. Violence builds fear. Donations build popularity.")


func _page_heat() -> void:
	var me := GameState.get_player()
	var after := HeatSystem.forecast(me, TurnManager.pending_orders)
	var now := int(round(me.heat))
	_col.add_child(Deco.label("Heat %d" % now, 34, Deco.DARK, Deco.title()))
	_p("How badly the police want you. It cools by %d a week if you leave it alone." % int(ActionDefs.HEAT_NATURAL_DECAY))
	_bars([["Now", me.heat / 100.0, str(now), Deco.RED_INK], ["End of week", after / 100.0, str(int(round(after))), Deco.RED]])
	if me.heat_slow_weeks > 0:
		_p("A paid cop is slowing things down: %d%% less heat from everything for %s." % [int(round((1.0 - me.heat_slow) * 100)), "this week" if me.heat_slow_weeks == 1 else "%d more weeks" % me.heat_slow_weeks])
	_h2("What happens when")
	var marks := [[ActionDefs.HEAT_LOW_THRESHOLD, "Your men start getting arrested"], [ActionDefs.HEAT_MID_THRESHOLD, "Raids on your businesses"], [ActionDefs.HEAT_HIGH_THRESHOLD, "They come for you, and it's over"]]
	for i in marks.size():
		var reached: bool = me.heat >= marks[i][0]
		_step(str(int(marks[i][0])), marks[i][1], reached and (i == marks.size() - 1 or me.heat < marks[i + 1][0]), reached)
	_h2("This week's plan")
	var any := false
	for i in TurnManager.pending_orders.size():
		var h := ActionSystem.order_heat(TurnManager.pending_orders[i], me)
		if absf(h) >= 0.5:
			_order_row(i, "%+d heat" % int(round(h)))
			any = true
	if not any:
		_p("Nothing the police would mind.")
	_h2("Cool it down")
	_row(HudBrass.icon_tex("bribe"), "icon", "Bribe the police", "From %s's own pocket" % me.boss_name.get_slice(" ", 0), func(): follow({"kind": "boss"}))


## This week's plan could end the game: say so before it is carried out.
func _page_danger() -> void:
	var me := GameState.get_player()
	var heat := int(round(HeatSystem.forecast(me, TurnManager.pending_orders)))
	var how := HeatSystem.danger(me, TurnManager.pending_orders)
	_col.add_child(Deco.label("This could finish you", 34, Deco.RED_INK, Deco.title()))
	if how == "raided":
		_p("Heat should reach about [b]%d[/b] this week. From %d the police raid you, and you have only one place left for them to close. Lose it and the game is over." % [heat, int(ActionDefs.HEAT_MID_THRESHOLD)])
	else:
		_p("Heat should reach about [b]%d[/b] this week, and a job that goes wrong adds a few more. At %d they arrest %s and the game is over." % [heat, int(ActionDefs.HEAT_HIGH_THRESHOLD), me.boss_name])
	_bars([["Now", me.heat / 100.0, str(int(round(me.heat))), Deco.RED_INK], ["After plan", heat / 100.0, str(heat), Deco.RED]])
	_p("Take violent jobs off the plan, do them at night, or pay the police.")
	_buttons([Deco.big("See what brings heat", func(): follow({"kind": "heat"})), Deco.big("Go ahead anyway", func(): menu_action.emit("start_anyway"), "", true)])


func _page_cash() -> void:
	var me := GameState.get_player()
	var flow := TurnManager.income_breakdown(me.gang_id)
	var spend := ActionSystem.pending_cash(TurnManager.pending_orders, me)
	_col.add_child(Deco.label(HudStyle.money(me.cash), 34, Deco.DARK, Deco.title()))
	_p("In the safe at the club.%s" % (" %s of it is set aside for this week's plan." % HudStyle.money(spend) if spend > 0 else ""))
	_h2("A normal week")
	var top := maxf(1.0, maxf(flow["legal"] + flow["illegal"], flow["upkeep"]))
	_bars([["Fronts", flow["legal"] / top, HudStyle.money(flow["legal"]), Deco.GREEN_INK],
		["Protection and rackets", flow["illegal"] / top, HudStyle.money(flow["illegal"]), Deco.GREEN_INK],
		["Wages and bribes", flow["upkeep"] / top, HudStyle.money(-flow["upkeep"]), Deco.RED_INK]])
	_p("[b]%s a week[/b] when it's all counted." % HudStyle.signed_money(flow["net"]))
	var book := Booze.ledger(me.gang_id, GameState.grid)
	if book["made"] > 0 or book["wanted"] > 0:
		_h2("Booze")
		var most := maxf(1.0, maxf(book["made"], book["wanted"]))
		_bars([["You bring in", book["made"] / most, Booze.crates(book["made"]), Deco.GREEN_INK],
			["Your places can pour", book["wanted"] / most, Booze.crates(book["wanted"]), Deco.BLUE_INK]])
		var words := "Worth %s a week, counted in the takings above." % HudStyle.money(book["worth"])
		if book["made"] < book["wanted"]:
			words += " Another source would find buyers in your own back rooms."
		elif book["sold"] > 0:
			words += " %s sold to strangers. Another bar or card table would make more of them." % RacketDefs._cap(Booze.crates(book["sold"]))
		_p(words)
	var held := _holdings()
	var earners: Array = held["fronts"] + held["paying"]
	earners.sort_custom(func(a, b): return weekly_take(_biz(a), a[0]) > weekly_take(_biz(b), b[0]))
	if not earners.is_empty():
		_h2("Best earners")
		for lot in earners.slice(0, 6):
			_lot_row(lot[0], lot[1], "%s a week" % HudStyle.money(weekly_take(_biz(lot), lot[0])))


func _page_goals() -> void:
	_col.add_child(Deco.label("Goals", 34, Deco.DARK, Deco.title()))
	_p("One stays pinned to the map. The rest wait here.")
	for g in Goals.all():
		_h2(g["title"])
		_p("Done." if g["done"] else g["text"])
		_bars([[_cap(g["unit"]), float(g["have"]) / g["need"], "%d of %d" % [g["have"], g["need"]], Deco.GREEN_INK]])


func _page_rivals() -> void:
	_col.add_child(Deco.label("Rivals", 34, Deco.DARK, Deco.title()))
	for gang_id in GameState.gangs:
		var g: GangData = GameState.gangs[gang_id]
		if g.is_player:
			continue
		var held := 0
		var blocks := 0
		for block: Block in GameState.grid.blocks.values():
			blocks += int(TerritorySystem.is_fully_controlled(block, gang_id))
			for b in block.businesses:
				held += int(b.is_controlled_by(gang_id))
		_h2(g.display_name)
		if g.is_eliminated:
			_p("Finished.")
			continue
		_bars([["Businesses", held / 100.0, str(held), IsoCityView.gang_color(gang_id).darkened(0.25)],
			["Whole blocks", blocks / 20.0, str(blocks), IsoCityView.gang_color(gang_id).darkened(0.25)],
			["Muscle", g.total_strength / 100.0, str(g.total_strength), IsoCityView.gang_color(gang_id).darkened(0.25)]])
		_p("%s in cash, %s a week. Heat %d." % [HudStyle.money(g.cash), HudStyle.signed_money(TurnManager.income_breakdown(gang_id)["net"]), int(round(g.heat))])


## How the last week went, order by order; the newspaper has the rest.
func _page_week() -> void:
	if last_week.is_empty():
		_page_idle()
		return
	_col.add_child(Deco.label("Week %d is over" % last_week["week"], 34, Deco.DARK, Deco.title()))
	var dc: int = last_week["cash"]
	var dh := int(round(last_week["heat"]))
	_p("[b]%s[/b] cash,  [b]%+d[/b] businesses,  [b]%+d[/b] heat%s" % [HudStyle.signed_money(dc), last_week["businesses"], dh,
			",  [b]%+d[/b] blocks" % last_week["blocks"] if last_week["blocks"] != 0 else ""])
	_buttons([Deco.big("Read the newspaper", func(): paper_wanted.emit(), "", true)])
	var groups := {"Your outfit": [], "The police": [], "Rivals": []}
	for r in last_week["results"]:
		if r["text"] == "":               ## a key event not answered yet
			continue
		groups["The police" if r.get("police", false) else ("Your outfit" if r["gang_id"] == GameState.player_gang_id else "Rivals")].append(r)
	for k in groups:
		if groups[k].is_empty():
			continue
		_h2(k)
		for r in groups[k]:
			_col.add_child(_news(r))


func _news(r: Dictionary) -> Control:
	var h := Deco.hbox(12)
	var bar := ColorRect.new()
	bar.custom_minimum_size.x = 6
	bar.color = (Deco.GREEN_INK if r["ok"] else Deco.RED_INK) if r["gang_id"] == GameState.player_gang_id else Deco.FADED
	h.add_child(bar)
	h.add_child(Deco.label(_cap(r["text"].trim_prefix("You: ")), 21, Deco.DARK, null, true))
	var b := Deco.Hit.new(h, Deco.box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 5, 5), Deco.box(Color(0, 0, 0, 0.08), Color.TRANSPARENT, 0, 5, 5))
	var block: Block = GameState.grid.blocks.get(r["block_id"])
	if block != null and not block.businesses.is_empty():
		b.tooltip_text = "Show where"
		b.pressed.connect(func(): follow({"kind": "lot", "block": block, "slot": 0}))
		b.hovered.connect(func(on): hover_lot.emit(block.block_id if on else "", -1))
	else:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _page_menu() -> void:
	_col.add_child(Deco.label("Menu", 34, Deco.DARK, Deco.title()))
	var muted := AudioServer.is_bus_mute(0)
	for m in [["resume", "Resume"], ["sound", "Turn sound %s" % ("on" if muted else "off")], ["cycle", "%s day, night and weather" % ("Stop" if city_view.cycle_on else "Run")],
			["fit", "Show the whole city"], ["gear", "Weapons, cars and thugs"]]:
		var id: String = m[0]
		_col.add_child(Deco.big(m[1], func(): menu_action.emit(id)))
	_fold("Quit", func():
		_p("Games can't be saved yet, so this one will be lost.")
		_col.add_child(Deco.big("Quit and lose this game", func(): menu_action.emit("quit"), "", true)))
	_h2("Keys")
	_p("[b]Drag[/b] or [b]WASD[/b] to move, [b]wheel[/b] to zoom, [b]Home[/b] for the whole city.\n[b]1[/b] for the boss, [b]2[/b] and up for the captains.\n[b]Tab[/b] turns the pages here, [b]Esc[/b] backs out.\n[b]P[/b] opens weapons and cars, [b]M[/b] changes the weather, [b]Enter[/b] starts the week.")


# ---------------------------------------------------------------- the other two tabs

func _people_tab() -> void:
	var me := GameState.get_player()
	_col.add_child(Deco.label("People", 34, Deco.DARK, Deco.title()))
	_p("%d gangster%s in %d crew%s. Muscle, talk, nerve." % [CrewSystem.headcount(me), "" if CrewSystem.headcount(me) == 1 else "s", me.crews.size(), "" if me.crews.size() == 1 else "s"])
	for c in me.crews:
		_h2("%s, %d action%s left" % [c.display_name(), c.actions_left, "" if c.actions_left == 1 else "s"])
		for g in c.people():
			_person_row(g.person(), "Captain" if g.is_captain else _cap(g.person().best_role()), true)
	_buttons([Deco.big("Weapons, cars and thugs", func(): gear_wanted.emit(), "Kit out your crews (P)")])
	_h2("Looking for work")
	if me.recruit_pool.is_empty():
		_p("Nobody's asking this week. More influence brings more men.")
	elif me.crews.size() > 1:
		_hire_into_line()
	for i in me.recruit_pool.size():
		var r: Dictionary = me.recruit_pool[i]
		var p: Person = GameState.population.get_person(r["person_id"])
		_person_row(p, "%s, %s a week" % [_cap(p.best_role()), HudStyle.money(r["wage"])], true)
		_hire_button(i)
	if not me.in_custody.is_empty():
		_h2("In police cells")
		for id in me.in_custody:
			_person_row(GameState.population.get_person(id), "Arrested")


func _businesses_tab() -> void:
	var held := _holdings()
	_col.add_child(Deco.label("Businesses", 34, Deco.DARK, Deco.title()))
	var none := true
	for group in [["fronts", "Yours"], ["paying", "Paying you"], ["holdouts", "Refusing"]]:
		var lots: Array = held[group[0]]
		if lots.is_empty():
			continue
		none = false
		_h2("%s, %d" % [group[1], lots.size()])
		for lot in lots:
			var b := _biz(lot)
			var note := "%s, %s a week" % [kind_name(b), HudStyle.money(weekly_take(b, lot[0]))]
			if group[0] == "fronts":
				note = "%s, %s a week" % ["%s, level %d" % [RacketDefs.racket_name(b.racket_id), b.racket_level] if b.racket_id != "" else "No racket yet", HudStyle.money(weekly_take(b, lot[0]))]
			elif group[0] == "holdouts":
				note = "%s, %s" % [kind_name(b), _nerve_word(b.resistance).to_lower()]
			_lot_row(lot[0], lot[1], note)
	if none:
		_p("Nothing yet. Extort a shop or buy one.")


# ---------------------------------------------------------------- words

## Two or three sentences on who someone is, from the population data.
static func bio(p: Person) -> String:
	var he := "She" if p.gender == "F" else "He"
	var pop: Population = GameState.population
	var roots := PopulationDefs.label(p.ethnicity)
	var t := ""
	if p.born_abroad:
		t += "%s came over from the old country%s. " % [he, " (%s)" % roots if roots != "" else ""]
	else:
		t += "%s was born in the city%s. " % [he, " to a%s %s family" % ["n" if roots.substr(0, 1).to_lower() in ["a", "e", "i", "o", "u"] else "", roots] if roots != "" else ""]
	var hood := pop.district_of(p.home_block_id)
	if hood != "":
		t += "%s lives in %s. " % [he, PopulationDefs.district_name(hood)]
	if not p.traits.is_empty():
		t += "Known as %s." % ", ".join(p.traits.slice(0, 3)).to_lower()
	return t.strip_edges()


# ---------------------------------------------------------------- folder tab

## A tab standing on its side against the map, its name reading upwards.
class SideTab extends Control:
	signal pressed
	const W := 54.0
	var text := ""
	var on := false:
		set(v):
			on = v
			queue_redraw()
	var _over := false

	func _init(label: String) -> void:
		text = label
		size = Vector2(W, Deco.bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 40)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func(): _over = true; queue_redraw())
		mouse_exited.connect(func(): _over = false; queue_redraw())

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			pressed.emit()

	func _draw() -> void:
		var s := Deco.box(Deco.PAPER if on or _over else Deco.PAPER_LO)
		s.corner_radius_top_left = 10
		s.corner_radius_bottom_left = 10
		draw_style_box(s, Rect2(0, 0, W + (4.0 if on else 0.0), size.y))
		draw_set_transform(Vector2(W * 0.5 + 8, size.y - 20), -PI / 2, Vector2.ONE)
		draw_string(Deco.bold(), Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Deco.DARK if on else Deco.FADED)
