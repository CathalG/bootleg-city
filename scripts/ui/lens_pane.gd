extends VBoxContainer
class_name LensPane
## The right-hand column (2026-12-19 UI redesign): what you have picked, on
## one LensCard at the top, and three lenses on the same outfit below it:
##
##   Personnel   crews as folder tabs down the left; captain and gangsters as
##               cards with portrait, stats, this week's orders, bio and history
##   Businesses  your fronts, rackets, payers and holdouts; Upgrade, Fortify,
##               New order, and racket pairing tips
##   Orders      this week's orders as cards; small pictures for the business
##               (zoom to it), the target (the owner) and the gangster sent
##               (click to send someone else); Night/Day and cancel
##
## Every card is the same LensCard, so a business, a person, a gangster, a
## racket or an order reads the same wherever it shows up.
## main.gd owns the game flow: it listens to the signals and calls refresh().

signal zoom_to(block: Block, slot: int)
signal order_on(action_id: String, block: Block, slot: int, at: Vector2)   ## queue an order on a lot from a card
signal cancel_order(index: int)
signal hover_lot(block_id: String, slot: int)                               ## "" clears
signal changed                                                              ## something here changed the game (assign, mode, hire...)
signal notice(message: String)
signal open_personnel(page: int)

const LENSES := ["Personnel", "Businesses", "Orders"]
const LENS_ICON := ["people", "business", "ledger"]

var city_view: IsoCityView
## Callable(order: Dictionary) -> String: full wording of an order (main._act_text).
var order_text: Callable

var context_box: VBoxContainer
var lenses: TabContainer
var _people_tabs: VBoxContainer
var _people_list: VBoxContainer
var _biz_list: VBoxContainer
var _orders_list: VBoxContainer
var _popup: PopupMenu
var _popup_calls: Array = []

## What the top card shows: {} or {kind: "business", block, slot} /
## {kind: "person", id} / {kind: "gangster", id} / {kind: "racket", block, slot} / {kind: "order", index}
var context := {}
var crew_tab := 0               ## crew shown in Personnel (index into crews); -1 = recruits
var _lot_index := {}            ## business_id -> [block, slot]


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_STOP

	context_box = VBoxContainer.new()
	add_child(context_box)

	lenses = TabContainer.new()
	lenses.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lenses.add_theme_stylebox_override("panel", HudBrass.frame_box("leather", 8))
	add_child(lenses)
	lenses.tab_changed.connect(func(_i): refresh())

	# Personnel: folder tabs for the crews down the left, cards beside them.
	var people := HBoxContainer.new()
	people.name = LENSES[0]
	people.add_theme_constant_override("separation", 6)
	_people_tabs = VBoxContainer.new()
	_people_tabs.add_theme_constant_override("separation", 4)
	people.add_child(_people_tabs)
	_people_list = _scroll_list(people)
	lenses.add_child(people)

	var biz := VBoxContainer.new()
	biz.name = LENSES[1]
	_biz_list = _scroll_list(biz)
	lenses.add_child(biz)

	var orders := VBoxContainer.new()
	orders.name = LENSES[2]
	_orders_list = _scroll_list(orders)
	lenses.add_child(orders)

	var bar := lenses.get_tab_bar()
	lenses.add_theme_font_size_override("font_size", 14)
	for i in LENSES.size():
		var tex := HudBrass.icon_tex(LENS_ICON[i])
		if tex != null:
			lenses.set_tab_icon(i, tex)
			bar.set_tab_icon_max_width(i, 18)

	_popup = PopupMenu.new()
	_popup.id_pressed.connect(func(id):
		if id >= 0 and id < _popup_calls.size():
			var cb: Callable = _popup_calls[id]
			if cb.is_valid():
				cb.call())
	add_child(_popup)


## Slimmer folder tabs than the ledger's, so all three lenses fit the column.
func _ready() -> void:
	for st in ["tab_selected", "tab_unselected", "tab_hovered"]:
		var box: StyleBox = lenses.get_theme_stylebox(st).duplicate()
		box.content_margin_left = 9
		box.content_margin_right = 9
		lenses.add_theme_stylebox_override(st, box)


func _scroll_list(parent: Control) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	scroll.add_child(v)
	parent.add_child(scroll)
	return v


# ---------------------------------------------------------------- public

func show_business(block: Block, slot: int) -> void:
	context = {"kind": "business", "block": block, "slot": slot}
	refresh()


func show_person(id: int) -> void:
	var me := GameState.get_player()
	context = {"kind": "gangster" if CrewSystem.find_gangster(me, id) != null else "person", "id": id}
	refresh()


func show_order(index: int) -> void:
	context = {"kind": "order", "index": index}
	refresh()


func clear_context() -> void:
	context = {}
	refresh()


func open_lens(i: int) -> void:
	lenses.current_tab = clampi(i, 0, LENSES.size() - 1)


func refresh() -> void:
	if not is_inside_tree():
		return
	lenses.set_tab_title(2, "Orders (%d)" % TurnManager.pending_orders.size() if not TurnManager.pending_orders.is_empty() else "Orders")
	_build_context()
	match lenses.current_tab:
		0: _build_personnel()
		1: _build_businesses()
		2: _build_orders()


# ---------------------------------------------------------------- context card

func _context_key() -> String:
	match context.get("kind", ""):
		"business", "racket":
			return "%s:%s/%d" % [context["kind"], context["block"].block_id, context["slot"]]
		"person", "gangster":
			return "person:%d" % context["id"]
		"order":
			return "order:%d" % context["index"]
	return ""


func _build_context() -> void:
	_clear(context_box)
	var spec := {}
	match context.get("kind", ""):
		"business":
			spec = business_spec(context["block"], context["slot"])
		"racket":
			spec = racket_spec(context["block"], context["slot"])
		"person", "gangster":
			var p: Person = GameState.population.get_person(context["id"])
			if p != null:
				spec = person_spec(p)
		"order":
			if context["index"] < TurnManager.pending_orders.size():
				spec = order_spec(context["index"])
	if spec.is_empty():
		context = {}
		spec = {"pic": HudBrass.icon_tex("help"), "pic_kind": "icon", "title": "Nothing picked",
			"sub": "Click a building on the map, or any card below.",
			"note": "Drag across blocks to pick several. Wheel zooms, WASD pans, Tab opens the ledger."}
	spec.erase("click")
	var card := LensCard.new(spec, true)
	context_box.add_child(card)


# ---------------------------------------------------------------- Personnel

func _build_personnel() -> void:
	_clear(_people_tabs)
	_clear(_people_list)
	var me := GameState.get_player()
	if not me.has_crews():
		return
	crew_tab = clampi(crew_tab, -1, me.crews.size() - 1)
	for i in me.crews.size():
		var crew: Crew = me.crews[i]
		var idx := i
		_people_tabs.add_child(_folder_tab(Portraits.of(crew.captain.person(), true) if crew.captain != null else null,
			crew.captain.last_name() if crew.captain != null else "Crew", "%s: %d of %d actions left.%s" % [
				crew.display_name(), crew.actions_left, CrewSystem.max_actions(crew), "\nNew orders go to this crew." if i == me.active_crew_idx else ""],
			crew_tab == i, func():
				crew_tab = idx
				refresh()))
	_people_tabs.add_child(_folder_tab(HudBrass.icon_tex("people"), "Hire", "People looking for work: open the recruits ledger.", false, func(): open_personnel.emit(1)))

	if crew_tab < 0:
		crew_tab = 0
	var crew: Crew = me.crews[crew_tab]
	_people_list.add_child(_crew_header(me, crew, crew_tab))
	for g in crew.people():
		_people_list.add_child(_card(gangster_spec(g, crew)))
	if not me.in_custody.is_empty():
		_people_list.add_child(_caption("In police custody"))
		for id in me.in_custody:
			var p: Person = GameState.population.get_person(id)
			if p != null:
				var s := person_spec(p)
				s["tag"] = "Custody"
				s["tag_color"] = HudBrass.LOCKED
				_people_list.add_child(_card(s))


## A folder tab standing on its side: the captain's photo and his name.
func _folder_tab(tex: Texture2D, label: String, tip: String, on: bool, cb: Callable) -> Control:
	var b := Button.new()
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(58, 78)
	var page := HudBrass.art("tab-selected.png" if on else "tab.png")
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var box: StyleBox
		if page != null:
			var t := StyleBoxTexture.new()
			t.texture = HudBrass.art("tab-selected.png" if (on or st == "pressed" or st == "hover_pressed") else "tab.png")
			t.set_texture_margin_all(10)
			t.modulate_color = Color(1.1, 1.06, 0.98) if st == "hover" else Color.WHITE
			box = t
		else:
			box = HudBrass.frame_box("parchment" if on else "leather", 4)
		b.add_theme_stylebox_override(st, box)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_top = 6
	col.offset_bottom = -4
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2)
	var pic := LensCard.Picture.new(tex, "portrait" if label != "Hire" else "icon", Vector2(40, 44))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	var l := Label.new()
	l.text = label
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.add_theme_font_override("font", HudBrass.serif(true))
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", HudBrass.PARCH_INK)
	col.add_child(l)
	b.add_child(col)
	b.pressed.connect(cb)
	return b


func _crew_header(me: GangData, crew: Crew, idx: int) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_l := HudBrass.value(17)
	name_l.text = crew.display_name()
	name_l.add_theme_color_override("font_color", HudBrass.BRASS_HI)
	row.add_child(name_l)
	var meter := PersonCard.ActionMeter.new()
	meter.set_actions(crew.actions_left, CrewSystem.max_actions(crew))
	row.add_child(meter)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var active := idx == me.active_crew_idx
	var give := Button.new()
	give.toggle_mode = true
	give.focus_mode = Control.FOCUS_NONE
	give.set_pressed_no_signal(active)
	give.text = "Giving orders" if active else "Give orders"
	give.tooltip_text = "New orders on the map go to this crew."
	give.add_theme_font_size_override("font_size", 12)
	give.pressed.connect(func():
		me.active_crew_idx = idx
		changed.emit())
	row.add_child(give)
	box.add_child(row)
	var gear := HudBrass.caption("strength %d  ·  %s  ·  wages %s/wk" % [int(round(CrewSystem.strength(crew))),
		"own turf" if CrewSystem.reach(crew) == 0 else "reach +%d" % CrewSystem.reach(crew), HudStyle.money(_crew_wages(crew))])
	gear.tooltip_text = "Weapons, vehicles and thugs: Manage crew (P)."
	gear.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(gear)
	var manage := LensCard._flat_button("Manage crew: weapons, cars, thugs (P)", "Open the personnel ledger")
	manage.add_theme_color_override("font_color", HudBrass.CAPTION)
	manage.add_theme_color_override("font_hover_color", HudBrass.BRASS_HI)
	manage.alignment = HORIZONTAL_ALIGNMENT_LEFT
	manage.pressed.connect(func(): open_personnel.emit(0))
	box.add_child(manage)
	return box


static func _crew_wages(crew: Crew) -> int:
	var w := 0
	for g in crew.people():
		w += g.wage
	return w


func gangster_spec(g: Gangster, crew: Crew) -> Dictionary:
	var p := g.person()
	var me := GameState.get_player()
	var weeks := GameState.current_turn - g.hired_turn
	var mine := _orders_of(g.person_id)
	var s := {
		"key": "person:%d" % g.person_id, "kind": "gangster",
		"pic": Portraits.of(p, true), "pic_kind": "portrait", "pic_badge": "captain" if g.is_captain else "",
		"title": ("Capt. " if g.is_captain else "") + p.full_name(),
		"sub": "%d  ·  %s  ·  with you %d week%s" % [p.age, PopulationDefs.label(p.ethnicity), weeks, "" if weeks == 1 else "s"],
		"stats": [
			{"icon": "stats", "text": "%s %.1f" % [p.best_role(), Gangster.quality_of(p)], "tip": "Best role and how good he is at it (1-10)."},
			{"icon": "wage", "text": HudStyle.money(g.wage), "tip": "Wage a week."},
			{"icon": "muscle", "text": "%.1f" % g.strength(), "tip": "Strength in a fight, before weapons."},
			{"icon": "actions", "text": "%d order%s" % [mine.size(), "" if mine.size() == 1 else "s"], "tip": "Orders he's on this week."},
		],
		"click": func(): show_person(g.person_id),
		"more": func(): return _person_more(p, g),
	}
	## His orders this week as little icons: click one to send someone else.
	var links: Array = []
	for i in mine:
		var o: Dictionary = TurnManager.pending_orders[i]
		var idx: int = i
		links.append({"pic": HudBrass.icon_tex(ActionCatalog.get_def(o.get("action", "extort")).get("icon", "extort")), "pic_kind": "icon",
			"tip": order_text.call(o).split("\n")[0] + "\nClick to send someone else.",
			"cb": func(btn: Control): _reassign_menu(idx, btn)})
	s["links"] = links
	var actions: Array = []
	if not g.is_captain:
		actions.append({"icon": "captain", "tip": "Make him a captain with a crew of his own (%s, +%s a week)." % [HudStyle.money(CrewDefs.PROMOTE_COST), HudStyle.money(CrewDefs.CAPTAIN_WAGE_BONUS)],
			"disabled": me.cash < CrewDefs.PROMOTE_COST, "cb": func(_b): _after(CrewSystem.promote(me, g.person_id))})
		if me.crews.size() > 1:
			actions.append({"icon": "crew", "tip": "Move him to another crew.", "cb": func(btn: Control): _move_menu(g.person_id, crew, btn)})
	actions.append({"icon": "", "text": "Let go", "tip": "Take him off the payroll.", "cb": func(_b): _after(CrewSystem.dismiss(me, g.person_id))})
	s["actions"] = actions
	return s


func _orders_of(person_id: int) -> Array:
	var out: Array = []
	for i in TurnManager.pending_orders.size():
		if TurnManager.pending_orders[i].get("gangster_id", -1) == person_id:
			out.append(i)
	return out


func _after(err: String) -> void:
	if err != "":
		notice.emit(err)
	changed.emit()


func _move_menu(person_id: int, from: Crew, at: Control) -> void:
	var me := GameState.get_player()
	var items: Array = []
	for c in me.crews:
		if c != from:
			var to: Crew = c
			items.append({"label": "To the %s" % c.display_name(), "cb": func(): _after(CrewSystem.move(me, person_id, to))})
	_menu(items, at)


## Who could carry out order `index` instead: the crew's people, best fit first.
func _reassign_menu(index: int, at: Control) -> void:
	if index >= TurnManager.pending_orders.size():
		return
	var me := GameState.get_player()
	var o: Dictionary = TurnManager.pending_orders[index]
	var crew := TurnManager.order_crew(me, o)
	if crew == null:
		return
	var key := TurnManager.order_key(o)
	var people := crew.people()
	people.sort_custom(func(a, b): return CrewSystem.fit_for(a, key) > CrewSystem.fit_for(b, key))
	var load := CrewSystem.order_load(TurnManager.pending_orders, crew.crew_id)
	var items: Array = []
	for g in people:
		var pid := g.person_id
		var busy: int = load.get(pid, 0)
		var label := "%s%s  (fit %.1f%s)" % ["✓ " if o.get("gangster_id", -1) == pid else "", g.full_name(), CrewSystem.fit_for(g, key),
			", %d order%s already" % [busy, "" if busy == 1 else "s"] if busy > 0 and o.get("gangster_id", -1) != pid else ""]
		items.append({"label": label, "cb": func():
			o["gangster_id"] = pid
			changed.emit()})
	_menu(items, at)


func _menu(items: Array, at: Control) -> void:
	_popup.clear()
	_popup_calls.clear()
	for i in items.size():
		_popup.add_item(items[i]["label"], i)
		_popup.set_item_disabled(i, items[i].get("disabled", false))
		_popup_calls.append(items[i]["cb"])
	var pos := at.get_screen_position() + Vector2(0, at.size.y) if at != null else get_viewport().get_mouse_position()
	_popup.position = Vector2i(pos)
	_popup.reset_size()
	_popup.popup()


## The fold-out on a person's card: a short bio, attribute bars, family and
## (for your people) what they've done for you.
func _person_more(p: Person, g: Gangster = null) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.add_child(_ink(bio(p)))
	box.add_child(PersonCard.AttrBars.new(p))
	if g != null:
		box.add_child(_section("Record"))
		if g.history.is_empty():
			box.add_child(_ink("[color=#6b5238]Nothing on his record with you yet.[/color]"))
		else:
			var t := ""
			for i in range(g.history.size() - 1, maxi(-1, g.history.size() - 9), -1):
				var h: Dictionary = g.history[i]
				t += "[color=#6b5238]Wk %d[/color]  [color=#%s]%s[/color]\n" % [h["turn"] + 1, "21692a" if h["ok"] else "a0281c", h["text"]]
			box.add_child(_ink(t.strip_edges()))
	return box


## Two or three sentences on who someone is, from the population data.
static func bio(p: Person) -> String:
	var he := "She" if p.gender == "F" else "He"
	var pop: Population = GameState.population
	var t := "[b]%s[/b], %d. " % [p.full_name(), p.age]
	var roots := PopulationDefs.label(p.ethnicity)
	if p.born_abroad:
		t += "%s came over from the old country%s. " % [he, " (%s)" % roots if roots != "" else ""]
	else:
		t += "%s was born in the city%s. " % [he, " to a%s %s family" % ["n" if roots.substr(0, 1).to_lower() in ["a", "e", "i", "o", "u"] else "", roots] if roots != "" else ""]
	var hood := pop.district_of(p.home_block_id) if pop != null else ""
	if p.occupation != "":
		t += "%s %s" % [he, "works as a %s" % p.occupation.to_lower() if p.is_working() else "is %s" % p.occupation.to_lower()]
		t += " and lives in %s. " % (PopulationDefs.district_name(hood) if hood != "" else "block " + p.home_block_id) if p.home_block_id != "" else ". "
	if pop != null:
		var rel := pop.relatives_of(p.id)
		var fam: Array = []
		if rel.get("spouse", -1) >= 0:
			fam.append("married to %s" % pop.get_person(rel["spouse"]).first_name)
		elif p.widowed:
			fam.append("widowed")
		var kids: int = rel.get("children", []).size()
		if kids > 0:
			fam.append("%d child%s" % [kids, "" if kids == 1 else "ren"])
		var sibs: int = rel.get("siblings", []).size()
		if sibs > 0:
			fam.append("%d brother%s or sister%s in the city" % [sibs, "" if sibs == 1 else "s", "" if sibs == 1 else "s"])
		if not fam.is_empty():
			t += "Family: %s. " % ", ".join(fam)
	if not p.traits.is_empty():
		t += "Known as %s." % ", ".join(p.traits.slice(0, 3)).to_lower()
	return t.strip_edges()


func person_spec(p: Person) -> Dictionary:
	var me := GameState.get_player()
	var g := CrewSystem.find_gangster(me, p.id)
	if g != null:
		return gangster_spec(g, CrewSystem.crew_of(me, p.id))
	var pop: Population = GameState.population
	var hood := pop.district_of(p.home_block_id)
	var s := {
		"key": "person:%d" % p.id, "kind": "person",
		"pic": Portraits.of(p), "pic_kind": "portrait",
		"title": p.full_name(),
		"sub": "%d  ·  %s  ·  %s" % [p.age, PopulationDefs.label(p.ethnicity), p.occupation],
		"stats": [
			{"icon": "territory", "text": PopulationDefs.district_name(hood) if hood != "" else p.home_block_id, "tip": "Where they live."},
			{"icon": "resistance", "text": "%d%%" % int(round(pop.extortion_resistance(p.id) * 100.0)), "tip": "How hard they'd resist being squeezed."},
			{"icon": "stats", "text": "%s %.1f" % [p.best_role(), Gangster.quality_of(p)], "tip": "What they'd be good for, if they signed on."},
		],
		"click": func(): show_person(p.id),
		"more": func(): return _person_more(p),
		"actions": [],
	}
	if p.deceased:
		s["tag"] = "Dead"
		s["tag_color"] = Color(0.2, 0.2, 0.2)
	var home := _locate(p.home_business_id)
	if not home.is_empty():
		s["actions"].append({"icon": "zoom", "tip": "Show where they live.", "cb": func(_b): zoom_to.emit(home[0], home[1])})
	var work := _locate(p.job_business_id)
	if not work.is_empty():
		s["actions"].append({"icon": "business", "tip": "Show where they work.", "cb": func(_b):
			zoom_to.emit(work[0], work[1])
			show_business(work[0], work[1])})
	return s


# ---------------------------------------------------------------- Businesses

func _build_businesses() -> void:
	_clear(_biz_list)
	var me := GameState.player_gang_id
	var fronts: Array = []
	var rackets: Array = []
	var paying: Array = []
	var holdouts: Array = []
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			var b: Business = block.businesses[i]
			if b.is_controlled_by(me):
				(fronts if b.is_front() else paying).append([block, i])
				if b.racket_id != "":
					rackets.append([block, i])
			elif b.status == Business.Status.RESISTING and b.resisting_against_gang_id == me:
				holdouts.append([block, i])
	var sort := func(a, b): return a[0].businesses[a[1]].gross_income > b[0].businesses[b[1]].gross_income
	paying.sort_custom(sort)
	for group in [["Fronts", fronts], ["Rackets", rackets], ["Paying you", paying], ["Holding out", holdouts]]:
		if group[1].is_empty():
			continue
		_biz_list.add_child(_caption("%s  (%d)" % [group[0], group[1].size()]))
		for lot in group[1]:
			var spec := racket_spec(lot[0], lot[1]) if group[0] == "Rackets" else business_spec(lot[0], lot[1])
			_biz_list.add_child(_card(spec))
	if _biz_list.get_child_count() == 0:
		_biz_list.add_child(_ink("[color=#e0d0a8]Nothing yet. Extort a shop or buy a business.[/color]"))


func business_spec(block: Block, slot: int) -> Dictionary:
	var b: Business = block.businesses[slot]
	var me := GameState.get_player()
	var mine := b.is_controlled_by(me.gang_id)
	var pop: Population = GameState.population
	var owner := pop.owner_of(b.business_id) if pop != null else null
	var hood := pop.district_of(block.block_id) if pop != null else ""
	var tag := ""
	var tag_col := HudBrass.PARCH_MUTED
	var gcol := IsoCityView.gang_color(b.owner_gang_id).darkened(0.35)
	match b.status:
		Business.Status.NEUTRAL: tag = "Independent"
		Business.Status.PAYING: tag = "Pays you" if mine else "Pays %s" % _gang_short(b.owner_gang_id); tag_col = gcol
		Business.Status.FRONT: tag = "Your front" if mine else "%s front" % _gang_short(b.owner_gang_id); tag_col = gcol
		Business.Status.RESISTING: tag = "Holding out"; tag_col = Color(0.62, 0.32, 0.06)
		Business.Status.DESTROYED: tag = "Destroyed"; tag_col = HudBrass.LOCKED
	var stats: Array = [{"icon": "income", "text": "%s/wk" % HudStyle.money(b.gross_income), "tip": "What the business takes a week."}]
	if b.is_front():
		stats.append({"icon": "garrison", "text": str(b.garrison_strength), "tip": "Garrison: men holding the front."})
	else:
		stats.append({"icon": "extort", "text": "%s/wk" % HudStyle.money(b.base_protection_revenue), "tip": "Protection it pays (or would)."})
		stats.append({"icon": "resistance", "text": "%d%%" % int(round(b.resistance * 100.0)), "tip": "How hard the owner resists."})
	if b.upgrades.size() > 0:
		stats.append({"icon": "upgrade", "text": "×%d" % b.upgrades.size(), "tip": "Upgrades done."})
	if b.racket_id != "" and (b.owner_gang_id == me.gang_id or b.is_scouted_by(me.gang_id, GameState.current_turn)):
		stats.append({"icon": "racket", "text": RacketDefs.racket_name(b.racket_id), "tip": "Racket hidden here."})
	var s := {
		"key": "business:%s/%d" % [block.block_id, slot], "kind": "business",
		"pic": city_view.building_texture(b) if city_view != null else null, "pic_kind": "building",
		"title": BusinessDefs.display_name(b.econ_type),
		"sub": "Block %s%s%s" % [block.block_id.replace(",", "-"), "  ·  " + PopulationDefs.district_name(hood) if hood != "" else "",
			"  ·  " + owner.full_name() if owner != null else ""],
		"tag": tag, "tag_color": tag_col,
		"stats": stats.slice(0, 4),
		"click": func():
			show_business(block, slot)
			zoom_to.emit(block, slot),
		"hover": func(on: bool): hover_lot.emit(block.block_id if on else "", slot if on else -1),
		"more": func(): return _business_more(block, slot),
	}
	if mine and b.is_front():
		s["note"] = RacketDefs.pairing_note(b, block, GameState.grid)
	var actions: Array = [{"icon": "zoom", "tip": "Show it on the map.", "cb": func(_btn): zoom_to.emit(block, slot)}]
	if mine:
		actions.append(_order_button("upgrade", block, slot, "Upgrade: +25%% takings for %s." % HudStyle.money(ActionSystem.upgrade_price(b))))
		actions.append(_order_button("fortify", block, slot, ActionCatalog.get_def("fortify")["tip"]))
		if b.is_front() and b.racket_id == "":
			actions.append(_order_button("open_racket", block, slot, "Open a racket in it."))
	if owner != null:
		var oid := owner.id
		actions.append({"icon": "people", "tip": "The owner: %s." % owner.full_name(), "cb": func(_btn): show_person(oid)})
	actions.append({"icon": "actions", "tip": "New order on this business…", "cb": func(btn: Control): _new_order_menu(block, slot, btn)})
	s["actions"] = actions
	return s


## An action button that queues `id` on this lot, greyed with the reason when it can't.
func _order_button(id: String, block: Block, slot: int, tip: String) -> Dictionary:
	var me := GameState.get_player()
	var why := ActionSystem.business_problem(id, block, slot, me)
	return {"icon": ActionCatalog.get_def(id).get("icon", id) if id != "fortify" else "fortify", "tip": tip if why == "" else "%s\n%s" % [tip, why], "disabled": why != "",
		"cb": func(btn: Control): order_on.emit(id, block, slot, btn.get_screen_position() + Vector2(0, btn.size.y))}


## Every business order, with the ones that can't go here greyed out.
func _new_order_menu(block: Block, slot: int, at: Control) -> void:
	var me := GameState.get_player()
	var reach := CrewSystem.reachable_blocks(me, me.active_crew()) if me.has_crews() else {}
	var items: Array = []
	for cat in ActionCatalog.CATEGORIES:
		for id in ActionCatalog.actions_in(cat["id"]):
			if ActionCatalog.get_def(id).get("target", "") != "business":
				continue
			var why := ActionSystem.business_problem(id, block, slot, me, reach)
			var aid: String = id
			items.append({"label": ActionCatalog.action_name(id) + ("" if why == "" else "  –  " + why), "disabled": why != "",
				"cb": func(): order_on.emit(aid, block, slot, at.get_screen_position() + Vector2(0, at.size.y))})
	_menu(items, at)


func _business_more(block: Block, slot: int) -> Control:
	var b: Business = block.businesses[slot]
	var box := VBoxContainer.new()
	var t := "Takes [b]%s[/b] a week, pays [b]%s[/b] protection.\n" % [HudStyle.money(b.gross_income), HudStyle.money(b.base_protection_revenue)]
	if b.racket_id != "" and (b.owner_gang_id == GameState.player_gang_id or b.is_scouted_by(GameState.player_gang_id, GameState.current_turn)):
		t += "Racket: [b]%s[/b], about %s a week.\n" % [RacketDefs.racket_name(b.racket_id), HudStyle.money(RacketDefs.weekly_income(b, block, GameState.grid))]
	if b.damaged_until >= GameState.current_turn:
		t += "[color=#b8601a]Trashed: takings halved until week %d.[/color]\n" % (b.damaged_until + 1)
	if b.is_scouted_by(GameState.player_gang_id, GameState.current_turn) and b.owner_gang_id != GameState.player_gang_id:
		t += "[i]Scouting report:[/i] %s\n" % ActionSystem.scout_report(b, GameState.get_player())
	if GameState.population != null:
		t += "\n" + GameState.population.describe_business(b.business_id)
	box.add_child(_ink(t.strip_edges()))
	return box


func racket_spec(block: Block, slot: int) -> Dictionary:
	var b: Business = block.businesses[slot]
	var r := RacketDefs.get_def(b.racket_id)
	var cat_icon := {"Liquor": "crate", "Gambling": "racket", "Vice": "racket", "Money": "cash"}
	var s := {
		"key": "racket:%s/%d" % [block.block_id, slot], "kind": "racket",
		"pic": HudBrass.icon_tex(cat_icon.get(r.get("category", ""), "racket")), "pic_kind": "icon",
		"title": r.get("name", "Racket"),
		"sub": "Behind the %s at %s" % [BusinessDefs.display_name(b.econ_type).to_lower(), block.block_id.replace(",", "-")],
		"tag": r.get("category", ""), "tag_color": Color(0.42, 0.13, 0.36),
		"stats": [
			{"icon": "income", "text": "%s/wk" % HudStyle.money(RacketDefs.weekly_income(b, block, GameState.grid)), "tip": "What it brings in this week."},
			{"icon": "heat", "text": "+%.1f/wk" % r.get("heat", 0.0), "tip": "Police heat it adds every week."},
		],
		"note": RacketDefs.pairing_note(b, block, GameState.grid),
		"click": func():
			context = {"kind": "racket", "block": block, "slot": slot}
			refresh()
			zoom_to.emit(block, slot),
		"hover": func(on: bool): hover_lot.emit(block.block_id if on else "", slot if on else -1),
		"actions": [{"icon": "zoom", "tip": "Show it on the map.", "cb": func(_b): zoom_to.emit(block, slot)},
			_order_button("fortify", block, slot, "Fortify the front it hides in.")],
		"more": func(): return _ink(r.get("blurb", "")),
	}
	return s


# ---------------------------------------------------------------- Orders

func _build_orders() -> void:
	_clear(_orders_list)
	var me := GameState.get_player()
	if TurnManager.pending_orders.is_empty():
		_orders_list.add_child(_ink("[color=#e0d0a8]No orders yet. Pick one from the column on the left, or from a business card.[/color]"))
		return
	var cash := ActionSystem.pending_cash(TurnManager.pending_orders, me)
	_orders_list.add_child(_caption("%d order%s  ·  %s set aside  ·  resolve at End of Week" % [TurnManager.pending_orders.size(),
		"" if TurnManager.pending_orders.size() == 1 else "s", HudStyle.money(cash)]))
	for i in TurnManager.pending_orders.size():
		_orders_list.add_child(_card(order_spec(i)))


func order_spec(index: int) -> Dictionary:
	var o: Dictionary = TurnManager.pending_orders[index]
	var me := GameState.get_player()
	var id: String = o.get("action", o.get("type", ""))
	var def := ActionCatalog.get_def(id)
	var block: Block = GameState.grid.blocks.get(o.get("block_id", ""))
	var slot: int = o.get("slot", -1)
	var crew := TurnManager.order_crew(me, o)
	var full: String = order_text.call(o)
	var title := full.split("\n")[0]
	var where := ""
	if o.has("targets"):
		where = "%d businesses" % o["targets"].size()
	elif block != null:
		where = "Block %s" % block.block_id.replace(",", "-")
	var night: bool = ActionCatalog.uses_mode(id) and o.get("mode", "loud") == "quiet"
	var stats: Array = []
	if crew != null:
		stats.append({"icon": "crew", "text": crew.display_name(), "tip": "The crew carrying it out."})
	var cost := ActionSystem.order_cost(o, me)
	if cost > 0:
		stats.append({"icon": "cash", "text": HudStyle.money(cost), "tip": "Cash set aside for it."})
	var heat := ActionCatalog.heat_for(id, o.get("mode", "loud"))
	if heat >= 0.5:
		stats.append({"icon": "heat", "text": "+%d" % int(round(heat)), "tip": "Police heat, before bribes."})
	var s := {
		"key": "order:%d" % index, "kind": "order",
		"pic": HudBrass.icon_tex(def.get("icon", "extort")), "pic_kind": "icon",
		"title": (ActionCatalog.action_name(id) + (" the %s" % o["label"] if o.has("label") else "")) if o.get("type", "") == "act" else title,
		"sub": "%s%s" % [where, "  ·  quiet, at night" if night else ("  ·  loud, by day" if ActionCatalog.uses_mode(id) else "")],
		"stats": stats,
		"click": func():
			show_order(index)
			if block != null:
				zoom_to.emit(block, maxi(slot, 0)),
		"hover": func(on: bool): hover_lot.emit(o.get("block_id", "") if on else "", slot if on else -1),
		"more": func(): return _ink(full.replace("\n", "\n[color=#6b5238]") + ("[/color]" if "\n" in full else "")),
	}
	## Business, target, gangster: one small picture each.
	var links: Array = []
	if block != null and slot >= 0 and slot < block.businesses.size():
		var b: Business = block.businesses[slot]
		links.append({"pic": city_view.building_texture(b) if city_view != null else null, "pic_kind": "building",
			"tip": "%s at %s\nClick to look at it." % [BusinessDefs.display_name(b.econ_type), block.block_id],
			"cb": func(_btn):
				zoom_to.emit(block, slot)
				show_business(block, slot)})
		var owner := GameState.population.owner_of(b.business_id) if GameState.population != null else null
		if owner != null:
			var oid := owner.id
			links.append({"pic": Portraits.of(owner), "pic_kind": "portrait",
				"tip": "Target: %s, %d, %s\nClick for his file." % [owner.full_name(), owner.age, owner.occupation.to_lower()],
				"cb": func(_btn): show_person(oid)})
	var g := CrewSystem.find_gangster(me, o.get("gangster_id", -1))
	if g != null:
		links.append({"pic": Portraits.of(g.person(), true), "pic_kind": "portrait", "badge": "captain" if g.is_captain else "",
			"tip": "Sent: %s (fit %.1f)\nClick to send someone else." % [g.full_name(), CrewSystem.fit_for(g, TurnManager.order_key(o))],
			"cb": func(btn: Control): _reassign_menu(index, btn)})
	s["links"] = links
	var actions: Array = []
	if ActionCatalog.uses_mode(id):
		actions.append({"icon": "", "text": "Day" if night else "Night", "tip": "Do it %s instead." % ("loud, by day" if night else "quietly, at night"),
			"cb": func(_b):
				o["mode"] = "loud" if night else "quiet"
				changed.emit()})
	actions.append({"icon": "", "text": "✕", "tip": "Cancel it and get the action back.", "cb": func(_b): cancel_order.emit(index)})
	s["actions"] = actions
	return s


# ---------------------------------------------------------------- helpers

func _card(spec: Dictionary) -> LensCard:
	var c := LensCard.new(spec)
	c.selected = spec.get("key", "") != "" and spec.get("key", "") == _context_key()
	return c


func _caption(text: String) -> Label:
	var l := HudBrass.caption(text)
	return l


func _section(text: String) -> Label:
	var l := HudBrass.caption(text)
	l.add_theme_color_override("font_color", HudBrass.PARCH_MUTED)
	return l


func _ink(bbcode: String) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("default_color", HudBrass.PARCH_INK)
	label.add_theme_font_override("normal_font", HudBrass.serif())
	label.add_theme_font_override("bold_font", HudBrass.serif(true))
	label.add_theme_font_size_override("normal_font_size", 13)
	label.add_theme_font_size_override("bold_font_size", 13)
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.text = bbcode
	return label


func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _gang_short(gang_id: String) -> String:
	var g: GangData = GameState.get_gang(gang_id)
	return g.display_name if g else gang_id


## Block and slot of a business id ([] when it isn't on the map).
func _locate(business_id: String) -> Array:
	if business_id == "":
		return []
	if not _lot_index.has(business_id):     ## (re)build: a new game makes a new grid
		_lot_index.clear()
		for block: Block in GameState.grid.blocks.values():
			for i in block.businesses.size():
				_lot_index[block.businesses[i].business_id] = [block, i]
	return _lot_index.get(business_id, [])
