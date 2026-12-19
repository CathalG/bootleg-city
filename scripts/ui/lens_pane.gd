extends HBoxContainer
class_name LensPane
## The right-hand column (2026-12-19 UI redesign). Legal-folder tabs stand on
## its left edge, against the map: ORDERS, PERSONNEL, BUSINESSES, each its own
## pane. Above every pane sits one LensCard for whatever you picked (a map
## click or any card). Inside a pane, small sub-tabs hold the secondary views:
##
##   Orders       This week (order cards: business, target and gangster
##                pictures, Night/Day, cancel) | Last week (what happened)
##   Personnel    one sub-tab per crew (captain, gangsters, bio, record,
##                reassign) | Recruits (hire) | Custody
##   Businesses   All | Fronts | Rackets | Paying | Holdouts: Upgrade, Fortify,
##                New order, racket pairing tips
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

const PANES := ["orders", "personnel", "businesses"]
const PANE_NAME := {"orders": "Orders", "personnel": "Personnel", "businesses": "Businesses"}
const PANE_ICON := {"orders": "ledger", "personnel": "people", "businesses": "business"}
const BIZ_SUBS := ["All", "Fronts", "Rackets", "Paying", "Holdouts"]
const TAB_W := 40.0

var city_view: IsoCityView
## Callable(order: Dictionary) -> String: full wording of an order (main._act_text).
var order_text: Callable
## Last week's events, [{gang_id, text, block_id, ok}] (main.gd sets it after End of Week).
var last_week: Array = []

var context_box: VBoxContainer
var pane := "orders"
var _tabs := {}                  ## pane id -> FolderTab
var _subtabs: HFlowContainer
var _list: VBoxContainer
var _scroll: ScrollContainer
var _popup: PopupMenu
var _popup_calls: Array = []

## What the top card shows: {} or {kind: "business", block, slot} /
## {kind: "person", id} / {kind: "gangster", id} / {kind: "racket", block, slot} / {kind: "order", index}
var context := {}
var sub := {"orders": "This week", "personnel": "", "businesses": "All"}   ## chosen sub-tab per pane
var _lot_index := {}            ## business_id -> [block, slot]


func _init() -> void:
	add_theme_constant_override("separation", 0)
	mouse_filter = Control.MOUSE_FILTER_STOP

	# The folder tabs, standing on their sides down the left edge.
	var strip := VBoxContainer.new()
	strip.custom_minimum_size.x = TAB_W
	strip.add_theme_constant_override("separation", -6)    ## tabs overlap a little, like a real folder
	var top_gap := Control.new()
	top_gap.custom_minimum_size.y = 150                    ## start below the picked-thing card
	strip.add_child(top_gap)
	for id in PANES:
		var t := FolderTab.new(PANE_NAME[id], PANE_ICON[id])
		var pid: String = id
		t.pressed.connect(func(): open_lens(pid))
		strip.add_child(t)
		_tabs[id] = t
	add_child(strip)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	add_child(body)
	context_box = VBoxContainer.new()
	body.add_child(context_box)

	_subtabs = HFlowContainer.new()
	_subtabs.add_theme_constant_override("h_separation", 2)
	_subtabs.add_theme_constant_override("v_separation", 2)
	body.add_child(_subtabs)
	var page := PanelContainer.new()
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_theme_stylebox_override("panel", HudBrass.frame_box("leather", 8))
	body.add_child(page)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	_scroll.add_child(_list)

	_popup = PopupMenu.new()
	_popup.id_pressed.connect(func(id):
		if id >= 0 and id < _popup_calls.size():
			var cb: Callable = _popup_calls[id]
			if cb.is_valid():
				cb.call())
	add_child(_popup)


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


## Open a pane ("orders", "personnel", "businesses"), optionally on a sub-tab.
func open_lens(id: String, sub_tab := "") -> void:
	if not PANE_NAME.has(id):
		return
	pane = id
	if sub_tab != "":
		sub[id] = sub_tab
	_scroll.scroll_vertical = 0
	refresh()


func refresh() -> void:
	if not is_inside_tree():
		return
	var n := TurnManager.pending_orders.size()
	_tabs["orders"].label = "Orders (%d)" % n if n > 0 else "Orders"
	for id in _tabs:
		_tabs[id].on = id == pane
	_build_context()
	_clear(_subtabs)
	_clear(_list)
	match pane:
		"orders": _build_orders()
		"personnel": _build_personnel()
		"businesses": _build_businesses()


## A row of small manila sub-tabs over the pane; `items` = [[id, label, tip]].
func _sub_row(items: Array) -> void:
	for it in items:
		var on: bool = sub[pane] == it[0]
		var b := Button.new()
		b.text = it[1]
		b.tooltip_text = it[2] if it.size() > 2 else ""
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", HudBrass.serif(true))
		b.add_theme_font_size_override("font_size", 12)
		for col in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(col, HudBrass.PARCH_INK if on else Color(0.24, 0.16, 0.08))
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			var tex := HudBrass.art("tab-selected.png" if on else "tab.png")
			var box: StyleBox
			if tex != null:
				var t := StyleBoxTexture.new()
				t.texture = tex
				t.set_texture_margin_all(10)
				t.content_margin_left = 8
				t.content_margin_right = 8
				t.content_margin_top = 4
				t.content_margin_bottom = 2
				t.modulate_color = Color(1.1, 1.06, 0.98) if st == "hover" and not on else Color.WHITE
				box = t
			else:
				box = HudBrass.frame_box("parchment" if on else "leather", 4)
			b.add_theme_stylebox_override(st, box)
		var id: String = it[0]
		b.pressed.connect(func():
			sub[pane] = id
			_scroll.scroll_vertical = 0
			refresh())
		_subtabs.add_child(b)


## A legal-folder tab on its side: rounded edge towards the map, its name
## reading upwards, the pane's icon at the top. Sprites: tab.png /
## tab-selected.png turned a quarter (the ledger's own folder tabs).
class FolderTab extends Control:
	signal pressed
	var label := "":
		set(v):
			label = v
			_fit()
	var icon := ""
	var on := false:
		set(v):
			on = v
			_place_text()
			queue_redraw()
	var _hover := false
	var _text: Label

	func _init(text: String, icon_name: String) -> void:
		icon = icon_name
		_text = Label.new()
		_text.add_theme_font_override("font", HudBrass.serif(true))
		_text.add_theme_font_size_override("font_size", 15)
		_text.rotation = -PI / 2
		_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_text)
		label = text
		resized.connect(_place_text)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = text
		mouse_entered.connect(func():
			_hover = true
			queue_redraw())
		mouse_exited.connect(func():
			_hover = false
			queue_redraw())

	func _fit() -> void:
		var w := HudBrass.serif(true).get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		custom_minimum_size = Vector2(LensPane.TAB_W, w + 58)
		if _text != null:
			_text.text = label
			_place_text()
		queue_redraw()

	## The name reads upwards from the bottom of the tab.
	func _place_text() -> void:
		if _text == null:
			return
		_text.reset_size()
		var off := 6.0 if not on else 2.0
		_text.position = Vector2(off + (size.x - off - _text.size.y) * 0.5 + (2.0 if on else 0.0), size.y - 12)
		_text.add_theme_color_override("font_color", HudBrass.PARCH_INK if on else Color(0.24, 0.16, 0.08))

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()
			accept_event()

	func _draw() -> void:
		var w := size.x + (4.0 if on else 0.0)        ## the open tab reaches into the page
		var off := 6.0 if not on else 2.0              ## closed tabs sit a little back
		var tex := HudBrass.art("tab-selected.png" if on else "tab.png")
		# Rotate so the tab's rounded top faces left: local x runs up the tab.
		draw_set_transform(Vector2(off, size.y), -PI / 2, Vector2.ONE)
		var r := Rect2(0, 0, size.y, w - off)
		if tex != null:
			var box := StyleBoxTexture.new()
			box.texture = tex
			box.set_texture_margin_all(10)
			box.modulate_color = Color(1.12, 1.08, 0.98) if _hover and not on else Color.WHITE
			draw_style_box(box, r)
		else:
			draw_style_box(HudBrass.frame_box("parchment" if on else "leather", 4), r)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var ic := HudBrass.icon_tex(icon)
		if ic != null:
			draw_texture_rect(ic, Rect2(Vector2(off + (w - off - 22) * 0.5, 10), Vector2(22, 22)), false)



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
	var me := GameState.get_player()
	if not me.has_crews():
		return
	var items: Array = []
	for i in me.crews.size():
		var crew: Crew = me.crews[i]
		items.append(["crew:%s" % crew.crew_id, crew.display_name().replace(" crew", "") + (" ★" if i == me.active_crew_idx else ""),
			"%s: %d of %d actions left.%s" % [crew.display_name(), crew.actions_left, CrewSystem.max_actions(crew), "\nNew orders go to this crew." if i == me.active_crew_idx else ""]])
	items.append(["recruits", "Recruits (%d)" % me.recruit_pool.size(), "People looking for work."])
	if not me.in_custody.is_empty():
		items.append(["custody", "Custody (%d)" % me.in_custody.size(), "Your people the police are holding."])
	var ids := items.map(func(it): return it[0])
	if not sub["personnel"] in ids:
		sub["personnel"] = "crew:%s" % me.active_crew().crew_id
	_sub_row(items)

	match sub["personnel"]:
		"recruits":
			_list.add_child(_caption("Looking for work  ·  signing on costs %s, then their wage" % HudStyle.money(CrewDefs.HIRE_COST)))
			var into := me.active_crew()
			for i in me.recruit_pool.size():
				var r: Dictionary = me.recruit_pool[i]
				var p: Person = GameState.population.get_person(r["person_id"])
				if p == null:
					continue
				var s := person_spec(p)
				var pid: int = r["person_id"]
				s["stats"].append({"icon": "wage", "text": HudStyle.money(r["wage"]), "tip": "Wage he'd want a week."})
				s["actions"].push_front({"icon": "", "text": "Hire %s" % HudStyle.money(CrewDefs.HIRE_COST), "disabled": me.cash < CrewDefs.HIRE_COST,
					"tip": "Sign him on to the %s. He can act this week." % into.display_name(),
					"cb": func(_b): _after(_hire(me, pid, into))})
				_list.add_child(_card(s))
			if me.recruit_pool.is_empty():
				_list.add_child(_ink("[color=#e0d0a8]Nobody's asking for work this week. Grow your influence.[/color]"))
		"custody":
			for id in me.in_custody:
				var p: Person = GameState.population.get_person(id)
				if p != null:
					var s := person_spec(p)
					s["tag"] = "Custody"
					s["tag_color"] = HudBrass.LOCKED
					_list.add_child(_card(s))
		_:
			var idx := 0
			for i in me.crews.size():
				if "crew:%s" % me.crews[i].crew_id == sub["personnel"]:
					idx = i
			var crew: Crew = me.crews[idx]
			_list.add_child(_crew_header(me, crew, idx))
			for g in crew.people():
				_list.add_child(_card(gangster_spec(g, crew)))


func _hire(me: GangData, person_id: int, crew: Crew) -> String:
	for i in me.recruit_pool.size():
		if me.recruit_pool[i]["person_id"] == person_id:
			return CrewSystem.hire(me, i, crew)
	return "They've moved on."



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
	var gear := _caption("strength %d  ·  %s  ·  wages %s/wk" % [int(round(CrewSystem.strength(crew))),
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
	var me := GameState.player_gang_id
	var groups := {"Fronts": [], "Rackets": [], "Paying": [], "Holdouts": []}
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			var b: Business = block.businesses[i]
			if b.is_controlled_by(me):
				groups["Fronts" if b.is_front() else "Paying"].append([block, i])
				if b.racket_id != "":
					groups["Rackets"].append([block, i])
			elif b.status == Business.Status.RESISTING and b.resisting_against_gang_id == me:
				groups["Holdouts"].append([block, i])
	groups["Paying"].sort_custom(func(a, b): return a[0].businesses[a[1]].gross_income > b[0].businesses[b[1]].gross_income)
	var items: Array = []
	for k in BIZ_SUBS:
		items.append([k, k if k == "All" else "%s (%d)" % [k, groups[k].size()]])
	_sub_row(items)
	for k in BIZ_SUBS.slice(1):
		if sub["businesses"] != "All" and sub["businesses"] != k:
			continue
		if groups[k].is_empty():
			if sub["businesses"] == k:
				_list.add_child(_ink("[color=#e0d0a8]None yet.[/color]"))
			continue
		if sub["businesses"] == "All":
			_list.add_child(_caption("%s  (%d)" % [k, groups[k].size()]))
		for lot in groups[k]:
			_list.add_child(_card(racket_spec(lot[0], lot[1]) if k == "Rackets" else business_spec(lot[0], lot[1])))
	if _list.get_child_count() == 0:
		_list.add_child(_ink("[color=#e0d0a8]Nothing yet. Extort a shop or buy a business.[/color]"))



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
	var cat_icon := {"Liquor": "crate", "Gambling": "racket-gambling", "Vice": "racket-vice", "Money": "cash"}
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
	var me := GameState.get_player()
	var mine := 0
	for r in last_week:
		if r["gang_id"] == me.gang_id:
			mine += 1
	_sub_row([["This week", "This week (%d)" % TurnManager.pending_orders.size(), "Orders waiting for End of Week."],
		["Last week", "Last week (%d)" % mine if not last_week.is_empty() else "Last week", "What happened when the last week ended."]])
	if sub["orders"] == "Last week":
		_build_last_week(me)
		return
	if TurnManager.pending_orders.is_empty():
		_list.add_child(_ink("[color=#e0d0a8]No orders yet. Pick one from the column on the left, or from a business card.[/color]"))
		return
	var cash := ActionSystem.pending_cash(TurnManager.pending_orders, me)
	_list.add_child(_caption("%d order%s  ·  %s set aside  ·  resolve at End of Week" % [TurnManager.pending_orders.size(),
		"" if TurnManager.pending_orders.size() == 1 else "s", HudStyle.money(cash)]))
	for i in TurnManager.pending_orders.size():
		_list.add_child(_card(order_spec(i)))


## Last week's events: yours first (good and bad), then the police, then rivals.
func _build_last_week(me: GangData) -> void:
	if last_week.is_empty():
		_list.add_child(_ink("[color=#e0d0a8]Nothing yet: end your first week.[/color]"))
		return
	var yours: Array = []
	var police: Array = []
	var rivals: Array = []
	for r in last_week:
		var t: String = r["text"]
		if "police" in t or "indicted" in t or "arrests" in t:
			police.append(r)
		elif r["gang_id"] == me.gang_id:
			yours.append(r)
		else:
			rivals.append(r)
	for group in [["Your outfit", yours], ["The police", police], ["Rivals", rivals]]:
		if group[1].is_empty():
			continue
		_list.add_child(_caption("%s  (%d)" % [group[0], group[1].size()]))
		for r in group[1]:
			_list.add_child(_event_row(r, me))


## One line of last week's news on a parchment slip: a tick or cross, the
## text, and a map pin when it happened somewhere you can look at.
func _event_row(r: Dictionary, me: GangData) -> Control:
	var slip := PanelContainer.new()
	slip.add_theme_stylebox_override("panel", HudBrass.frame_box("parchment", 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	slip.add_child(row)
	var mine: bool = r["gang_id"] == me.gang_id
	var mark := Label.new()
	mark.text = ("✓" if r["ok"] else "✗") if mine else "•"
	mark.add_theme_font_override("font", HudBrass.serif(true))
	mark.add_theme_font_size_override("font_size", 15)
	mark.add_theme_color_override("font_color", Color("#21692a") if mine and r["ok"] else (Color("#a0281c") if mine else IsoCityView.gang_color(r["gang_id"]).darkened(0.3)))
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(mark)
	var text := _ink(r["text"])
	row.add_child(text)
	var bid: String = r.get("block_id", "")
	var block: Block = GameState.grid.blocks.get(bid) if bid != "" else null
	if block != null:
		var pin := LensCard._flat_button("", "Show %s on the map." % bid)
		pin.icon = HudBrass.icon_tex("zoom")
		pin.expand_icon = true
		pin.custom_minimum_size = Vector2(26, 26)
		pin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		pin.pressed.connect(func(): zoom_to.emit(block, 0))
		row.add_child(pin)
		slip.mouse_entered.connect(func(): hover_lot.emit(bid, -1))
		slip.mouse_exited.connect(func(): hover_lot.emit("", -1))
	return slip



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
		actions.append({"icon": "day" if night else "night", "text": "Day" if night else "Night", "tip": "Do it %s instead." % ("loud, by day" if night else "quietly, at night"),
			"cb": func(_b):
				o["mode"] = "loud" if night else "quiet"
				changed.emit()})
	actions.append({"icon": "cancel", "text": "Cancel", "tip": "Cancel it and get the action back.", "cb": func(_b): cancel_order.emit(index)})
	s["actions"] = actions
	return s


# ---------------------------------------------------------------- helpers

func _card(spec: Dictionary) -> LensCard:
	var c := LensCard.new(spec)
	c.selected = spec.get("key", "") != "" and spec.get("key", "") == _context_key()
	return c


func _caption(text: String) -> Label:
	var l := HudBrass.caption(text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART    ## a long caption must not widen the pane
	l.custom_minimum_size.x = 60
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
