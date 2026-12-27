extends Control
## The game screen, built from the wireframe Cathal approved on 2026-12-24
## (docs/ui-wireframe). The city fills the middle; everything else is the
## planning phase laid over and round it:
##   TopBar      influence, heat, cash, map overlays, week, menu
##   ActionMenu  top left: what the picked captain, boss or building can do
##   CrewRow     bottom left: Francie and a portrait per captain
##   OrderBar    bottom: actions left, the order stack, Start week
##   DetailPane  right: one page on whatever is picked, plus People and Businesses
##   GangMap     on the city: a face over each of your people; click it to give him orders
##   SpeakerPane bottom right of the map: whoever is picked, or did something, talking
##   OrderDialog bottom middle of the map: the order being given
## Planning is four moves: pick someone, pick an action, pick a place, confirm.
## With a building already picked, the place is known.
##
## All of it hangs off `planning`, so the screens that play the week out can
## hide it and keep the city. Start week resolves everything at once, then the
## camera goes round the orders and shows each one happening while the people
## involved say how it went (_show_week); then the newspaper covers the map until the player is
## ready to plan again (_end_week).
## Look and widgets: Deco. Rules: ActionSystem, CrewSystem, TurnManager.

const EDGE := 18.0
const CLICK_SLOP := 6.0          ## a press that moves further than this drags the map
const MUSCLE_ORDER := ["extort", "takeover", "intimidate", "assault", "trash", "torch", "raid", "kill", "attack", "scout", "fortify", "patrol"]
const MONEY_ORDER := ["open_business", "open_racket", "upgrade", "donate", "bribe"]

var city_view: IsoCityView
var planning: Control
var top_bar: TopBar
var action_menu: ActionMenu
var crew_row: CrewRow
var order_bar: OrderBar
var pane: DetailPane
var personnel: PersonnelScreen       ## P: weapons, cars and thugs
var extort_area: ExtortArea
var speaker: SpeakerPane
var week_dial: WeekDial               ## and when
var _now := -1.0                      ## hours into the week being watched, -1 when it isn't
var _passing: Tween                   ## time running on to the next scene
var event_card: EventCard             ## what the week is showing just now
var paper: NewspaperScreen           ## the end of the week
var ending: EndingScreen              ## the end of the game
var choice: ChoiceCard                ## somebody wants an answer

var overlay := "turf"
var aiming := ""                     ## ActionCatalog id waiting for a click on the map
var patrol_path: Array = []          ## block ids clicked so far for a patrol
var _drawing := false                ## the mouse is held down, drawing a patrol
var _reach := {}                     ## blocks the active crew can extort in

var _hot_block: Block = null         ## under the mouse
var _hot_slot := -1
var _focus_block := ""               ## lit from the pane or the order stack
var _focus_slot := -1
var _press_at := Vector2.ZERO
var _pressed := false
var _dragged := false

var _options: PopupMenu              ## which racket, donation, bribe...
var _waiting := {}                   ## the order the pop-up is about

var _goal: Deco.Hit
var _goal_title: Label
var _goal_count: Label
var _goal_bar: Deco.Meter
var dialog: OrderDialog
var _draft := {}                      ## the order waiting to be confirmed (extort and patrol keep theirs on the map)
var _tag: Label
var _legend: Label
var _notice_box: Label
var _notice_tween: Tween
var _reporting := false               ## the week is being talked through; planning waits
var _corner: Control                  ## the speaker, the map's legend and the name under the mouse
var _hush: Control                    ## keeps the mouse off the plan meanwhile
var _scene := []                       ## what the camera is on: [result, block, slot], [] for nowhere
var _view_before := []                 ## where the player left the camera: [centre in lots, zoom]
var _heat_news: Array = []           ## arrests and raids, gathered while a week resolves


func _ready() -> void:
	add_child(preload("res://autoload/ScreenCapture.gd").new())   ## F12 / Claude screenshots (debug only)
	GameState.reset_new_game()
	EventBus.heat_event.connect(_on_heat_event)
	theme = Deco.make_theme()
	_build_city()
	planning = Control.new()
	planning.set_anchors_preset(Control.PRESET_FULL_RECT)
	planning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(planning)
	_build_map_widgets()
	_build_bars()
	_build_personnel()
	paper = NewspaperScreen.new()
	paper.closed.connect(_plan_next_week)
	add_child(paper)
	choice = ChoiceCard.new()
	add_child(choice)
	ending = EndingScreen.new()
	ending.new_game.connect(_new_game)
	add_child(ending)
	_refresh_all()
	_open_on_home.call_deferred()


# ---------------------------------------------------------------- build

func _build_city() -> void:
	city_view = IsoCityView.new()
	city_view.grid = GameState.grid
	city_view.map_buttons = false
	city_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	city_view.offset_top = Deco.TOP_H
	city_view.offset_bottom = -Deco.BAR_H
	city_view.offset_right = -Deco.SIDE_W
	city_view.mouse_filter = Control.MOUSE_FILTER_STOP
	city_view.gui_input.connect(_on_map_input)
	city_view.mouse_exited.connect(func(): _hover_at(Vector2(-1e6, -1e6)))
	city_view.view_moved.connect(func():
		if Rect2(Vector2.ZERO, city_view.size).has_point(city_view.get_local_mouse_position()):
			if not _reporting:
				_hover_at(city_view.get_local_mouse_position()))
	add_child(city_view)
	extort_area = ExtortArea.new(city_view)
	extort_area.picks_changed.connect(func():
		_refresh_dialog()
		_refresh_map())
	city_view.add_child(extort_area)


## What sits on the map itself.
func _build_map_widgets() -> void:
	action_menu = ActionMenu.new()
	action_menu.position = Vector2(0, Deco.TOP_H)
	action_menu.action_picked.connect(_on_action_picked)
	planning.add_child(action_menu)
	_options = PopupMenu.new()
	_options.id_pressed.connect(_on_option_chosen)
	## Cleared a frame later: some Godot versions hide the pop-up before they
	## report the chosen item, which would drop the order.
	_options.popup_hide.connect(func(): (func(): _waiting = {}).call_deferred())
	planning.add_child(_options)

	crew_row = CrewRow.new()
	crew_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	crew_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	crew_row.offset_left = EDGE
	crew_row.offset_bottom = -Deco.BAR_H - 14
	crew_row.offset_top = crew_row.offset_bottom
	crew_row.boss_picked.connect(func(): pane.open({"kind": "boss"}))
	crew_row.crew_picked.connect(func(i): pane.open({"kind": "crew", "index": i}))
	planning.add_child(crew_row)

	var right := -Deco.SIDE_W - DetailPane.SideTab.W - EDGE

	# The pinned goal.
	_goal_title = Deco.label("", 23, Deco.INK, Deco.bold())
	_goal_count = Deco.label("", 21, Deco.DIM)
	_goal_bar = Deco.Meter.new(0, Deco.BRASS, Color("#08100d"), Vector2(200, 13))
	_goal_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var under := Deco.hbox(14)
	under.add_child(_goal_bar)
	under.add_child(_goal_count)
	var goal_col := Deco.vbox(2)
	goal_col.add_child(_goal_title)
	goal_col.add_child(under)
	var rest := Deco.box(Color(Deco.PANEL, 0.94), Deco.BRASS, 2, 8, 13)
	_goal = Deco.Hit.new(goal_col, rest, Deco.box(Deco.PANEL_HI, Deco.BRASS, 2, 8, 13))
	_goal.tooltip_text = "See every goal"
	_goal.pressed.connect(func(): pane.open({"kind": "goals"}))
	_pin_top_right(_goal, right)

	# Bottom right: what the overlay's colours mean, and what is under the mouse.
	var corner := Deco.vbox(8)
	corner.alignment = BoxContainer.ALIGNMENT_END
	corner.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -Deco.SIDE_W - EDGE
	corner.offset_left = corner.offset_right
	corner.offset_bottom = -Deco.BAR_H - 14
	corner.offset_top = corner.offset_bottom
	_legend = _map_tag(Color(Deco.PANEL, 0.94), Deco.INK)
	_tag = _map_tag(Deco.PAPER, Deco.DARK)
	corner.add_child(_legend)
	corner.add_child(_tag)
	speaker = SpeakerPane.new()
	speaker.size_flags_horizontal = Control.SIZE_SHRINK_END
	speaker.line_started.connect(func(line):
		if speaker.is_playing():
			_go_and_see(line))
	speaker.spot = _over_the_scene
	speaker.finished.connect(func():
		_focus_lot("", -1)
		if _reporting:
			_end_week())
	speaker.words_out.connect(func(): event_card.finish())
	corner.add_child(speaker)
	event_card = EventCard.new()
	event_card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	event_card.grow_horizontal = Control.GROW_DIRECTION_END
	event_card.offset_top = Deco.TOP_H + EDGE
	event_card.offset_left = -Deco.SIDE_W * 0.5 - 52
	event_card.offset_right = event_card.offset_left
	planning.add_child(event_card)
	week_dial = WeekDial.new()
	week_dial.set_anchors_preset(Control.PRESET_CENTER_TOP)
	week_dial.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	week_dial.offset_top = Deco.TOP_H + EDGE
	week_dial.offset_left = -Deco.SIDE_W * 0.5 - 64
	week_dial.offset_right = week_dial.offset_left
	planning.add_child(week_dial)
	planning.add_child(corner)
	_corner = corner

	_notice_box = _map_tag(Color(Deco.PANEL, 0.96), Deco.INK)
	_notice_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_notice_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_notice_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_notice_box.offset_left = -Deco.SIDE_W * 0.5
	_notice_box.offset_right = _notice_box.offset_left
	_notice_box.offset_bottom = -Deco.BAR_H - 170
	_notice_box.offset_top = _notice_box.offset_bottom
	_notice_box.modulate.a = 0.0
	planning.add_child(_notice_box)

	# Bottom middle: the order being given. What else sits down there moves up.
	dialog = OrderDialog.new()
	dialog.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialog.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dialog.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialog.offset_left = -Deco.SIDE_W * 0.5
	dialog.offset_right = dialog.offset_left
	dialog.offset_bottom = -Deco.BAR_H - 14
	dialog.offset_top = dialog.offset_bottom
	dialog.confirmed.connect(_confirm_aim)
	dialog.cancelled.connect(_stop_aiming)
	dialog.changed.connect(_refresh_dialog)
	dialog.resized.connect(_make_room)
	dialog.visibility_changed.connect(_make_room)
	planning.add_child(dialog)


## The legend and notices sit above the order dialogue while it's open.
func _make_room() -> void:
	var lift := dialog.size.y + 12.0 if dialog.visible else 0.0
	_corner.offset_bottom = -Deco.BAR_H - 14 - lift
	_corner.offset_top = _corner.offset_bottom
	_notice_box.offset_bottom = -Deco.BAR_H - (14 + lift if dialog.visible else 170.0)
	_notice_box.offset_top = _notice_box.offset_bottom


func _pin_top_right(c: Control, right: float) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	c.offset_right = right
	c.offset_left = right
	c.offset_top = Deco.TOP_H + 14
	c.offset_bottom = c.offset_top
	planning.add_child(c)


func _map_tag(bg: Color, ink: Color) -> Label:
	var l := Deco.label("", 21, ink, Deco.bold())
	var s := Deco.box(bg, Color.TRANSPARENT, 0, 6, 7)
	s.content_margin_left = 16
	s.content_margin_right = 16
	l.add_theme_stylebox_override("normal", s)
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	l.visible = false
	return l


func _build_bars() -> void:
	pane = DetailPane.new()
	pane.city_view = city_view
	pane.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	pane.offset_left = -Deco.SIDE_W
	pane.offset_top = Deco.TOP_H
	pane.offset_bottom = -Deco.BAR_H
	pane.opened.connect(_on_page_opened)
	pane.hover_lot.connect(_focus_lot)
	pane.cancel_order.connect(func(i):
		TurnManager.cancel_order(i)
		pane.open({"kind": "idle"}))
	pane.changed.connect(_refresh_all)
	pane.notice.connect(_notice)
	pane.gear_wanted.connect(_toggle_personnel)
	pane.menu_action.connect(_on_menu_action)
	planning.add_child(pane)

	top_bar = TopBar.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = Deco.TOP_H
	top_bar.open_page.connect(func(kind): pane.open({"kind": kind}))
	top_bar.overlay_picked.connect(_set_overlay)
	planning.add_child(top_bar)

	order_bar = OrderBar.new()
	order_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	order_bar.offset_top = -Deco.BAR_H
	order_bar.order_picked.connect(func(i): pane.open({"kind": "order", "index": i}))
	order_bar.order_hovered.connect(func(i):
		var spot := DetailPane.order_lot(TurnManager.pending_orders[i]) if i >= 0 and i < TurnManager.pending_orders.size() else []
		_focus_lot("" if spot.is_empty() else spot[0].block_id, -1 if spot.is_empty() else spot[1]))
	order_bar.boss_page.connect(func(): pane.open_tab("people"))
	order_bar.start_week.connect(_start_week)
	pane.paper_wanted.connect(func():
		planning.visible = false
		paper.reopen())
	planning.add_child(order_bar)

	_hush = Control.new()
	_hush.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hush.mouse_filter = Control.MOUSE_FILTER_STOP
	_hush.visible = false
	planning.add_child(_hush)
	planning.move_child(_corner, -1)      ## the speaker can still be clicked on
	planning.move_child(order_bar, -1)    ## and the big button skips the lot


## The gear ledger keeps its brass look until it gets its own redesign.
func _build_personnel() -> void:
	personnel = PersonnelScreen.new()
	personnel.theme = HudBrass.make_theme()
	personnel.set_anchors_preset(Control.PRESET_FULL_RECT)
	personnel.offset_left = EDGE
	personnel.offset_right = -EDGE
	personnel.offset_top = Deco.TOP_H + EDGE
	personnel.offset_bottom = -Deco.BAR_H - EDGE
	personnel.visible = false
	personnel.changed.connect(_refresh_all)
	personnel.closed.connect(_toggle_personnel)
	personnel.notice.connect(_notice)
	planning.add_child(personnel)


## Start close in over your headquarters; Home fits the whole city.
func _open_on_home() -> void:
	city_view.fit_city()
	var hq := Goals.headquarters()
	if not hq.is_empty():
		city_view.look_at_units(city_view.block_centre_units(hq[0]), clampf(city_view.zoom * 2.4, 0.3, 0.8))


# ---------------------------------------------------------------- refresh

func _refresh_all() -> void:
	var page := pane.page
	top_bar.refresh()
	order_bar.refresh(city_view, page["index"] if page["kind"] == "order" else -1)
	var who: Variant = ""
	if page["kind"] == "boss":
		who = "boss"
	elif _picked_crew() != null:
		who = GameState.get_player().crews.find(_picked_crew())
	crew_row.refresh(who)
	pane.refresh()
	if personnel != null:
		personnel.refresh()
	var g := Goals.pinned()
	_goal_title.text = g["title"]
	_goal_count.text = "%d of %d" % [g["have"], g["need"]]
	_goal_bar.set_ratio(float(g["have"]) / g["need"])
	_refresh_menu()
	_refresh_dialog()
	_refresh_map()


## The crew on the open page: the crew itself, or the one its gangster is in.
func _picked_crew() -> Crew:
	var me := GameState.get_player()
	match pane.page["kind"]:
		"crew":
			return me.crews[pane.page["index"]] if pane.page["index"] < me.crews.size() else null
		"person":
			return CrewSystem.crew_of(me, pane.page["id"])
	return null


## The menu holds only what fits: a crew's work, the boss's money, or what can
## be done to the picked building.
func _refresh_menu() -> void:
	var me := GameState.get_player()
	var groups: Array = []
	var page := pane.page
	if page["kind"] == "boss":
		groups.append({"title": "%s's money, no actions" % me.boss_name.get_slice(" ", 0), "actions": _entries(MONEY_ORDER)})
	elif _picked_crew() != null:
		groups.append({"title": "%s's crew" % _picked_crew().captain.person().first_name, "actions": _entries(MUSCLE_ORDER)})
	elif page["kind"] == "lot":
		var block: Block = page["block"]
		var slot: int = page["slot"]
		var crew := me.active_crew()
		var men := _entries(MUSCLE_ORDER.filter(func(id): return id != "patrol" and _lot_problem(id, block, slot) == ""))
		if crew != null:
			var note := ""
			if men.is_empty():
				note = _lot_problem("fortify" if block.businesses[slot].is_controlled_by(me.gang_id) else "intimidate", block, slot)
			groups.append({"title": "Send %s's crew" % crew.captain.person().first_name, "note": note, "actions": men})
		var money := _entries(MONEY_ORDER.filter(func(id): return _lot_problem(id, block, slot) == "" or (id == "upgrade" and _racket_waiting(block, slot))), [block, slot])
		if not money.is_empty():
			groups.append({"title": "%s's money, no actions" % me.boss_name.get_slice(" ", 0), "actions": money})
	action_menu.show_groups(groups)
	action_menu.set_active(aiming)


func _entries(ids: Array, lot: Array = []) -> Array:
	return ids.map(func(id): return {"id": id, "problem": _cannot(id, lot)})


## Why an action can't be ordered right now ("" when it can).
func _cannot(id: String, lot: Array = []) -> String:
	var me := GameState.get_player()
	if not ActionCatalog.is_money(id):
		if me.has_crews() and me.active_crew().actions_left <= 0:
			return "%s has no actions left this week." % me.active_crew().display_name()
		return "" if me.actions_remaining() > 0 else "Out of actions this week."
	if id == "upgrade" and not lot.is_empty() and _racket_waiting(lot[0], lot[1]):
		return RacketGoals.problem(lot[0].businesses[lot[1]])
	var need: int = {"donate": 200, "open_racket": 250}.get(id, 0)
	if not lot.is_empty():
		need = maxi(need, _price(id, lot[0], lot[1]))
	if _free_cash() < need:
		return "Not enough cash: that takes %s." % HudStyle.money(need)
	if not lot.is_empty() and TurnManager.money_order_planned(_order(id, lot[0], lot[1])):
		return "Already in this week's plan."
	return ""


## One of your rackets with goals left before its next upgrade? (The order is
## shown greyed out, so you can see what it still wants.)
func _racket_waiting(block: Block, slot: int) -> bool:
	var b: Business = block.businesses[slot]
	return b.racket_id != "" and b.is_front() and b.owner_gang_id == GameState.player_gang_id \
			and not RacketGoals.is_top(b) and not RacketGoals.is_ready(b)


## Cash not yet spoken for by this week's plan.
func _free_cash() -> int:
	var me := GameState.get_player()
	return me.cash - ActionSystem.pending_cash(TurnManager.pending_orders, me)


func _price(id: String, block: Block, slot: int) -> int:
	match id:
		"open_business": return ActionSystem.open_business_price(block, block.businesses[slot], GameState.get_player())
		"upgrade": return ActionSystem.upgrade_price(block.businesses[slot])
	return 0


## Why this action can't be aimed at this lot or its block ("" when it can).
func _lot_problem(id: String, block: Block, slot: int) -> String:
	var me := GameState.get_player()
	if id == "extort":
		if TurnManager.extort_valid(block, slot, me.gang_id, _reach):
			return ""
		if block != null and not CrewSystem.reachable_blocks(me, me.active_crew()).has(block.block_id):
			return "Too far to extort: work a block you're in, or next to one you fully hold."
		return "Nothing to squeeze here."
	match ActionCatalog.get_def(id).get("target", ""):
		"business":
			return ActionSystem.business_problem(id, block, slot, me, id == "open_racket" and _buying(block, slot))
		"block":
			return ActionSystem.block_problem(id, block)
		"path":
			if not patrol_path.is_empty() and block != null and patrol_path.back() == block.block_id:
				return ""
			return ActionSystem.path_problem(patrol_path, block)
	return "?"


## Is this lot being bought or taken over this week? (a racket can follow)
func _buying(block: Block, slot: int) -> bool:
	return ["open_business", "takeover"].any(func(id):
		return TurnManager.money_order_planned({"action": id, "block_id": block.block_id, "slot": slot}))


func _refresh_map() -> void:
	var marked := {}           ## block_id -> Array[int]: lots with orders
	var marked_blocks := {}
	var mark := func(bid: String, slot: int):
		if not marked.has(bid):
			marked[bid] = [] as Array[int]
		marked[bid].append(slot)
	for o in TurnManager.pending_orders:
		if o.has("targets"):
			for t in o["targets"]:
				mark.call(t["block_id"], t["slot"])
		elif o.has("path"):
			for bid in o["path"]:
				marked_blocks[bid] = true
		elif o.has("slot"):
			mark.call(o["block_id"], o["slot"])
		else:
			marked_blocks[o["block_id"]] = true
	for bid in patrol_path:
		marked_blocks[bid] = true
	if _draft.has("slot"):
		mark.call(_draft["block_id"], _draft["slot"])
	elif not _draft.is_empty():
		marked_blocks[_draft["block_id"]] = true

	city_view.selected_ids.clear()
	city_view.focus_block_id = _focus_block
	city_view.focus_slot = _focus_slot
	city_view.hot_block_id = _hot_block.block_id if _hot_block != null else ""
	city_view.hot_slot = _hot_slot
	## Orders on a building dim every lot they can't go to; orders on a block
	## outline the block under the mouse.
	var lot_aim: bool = aiming != "" and (_extorting() or ActionCatalog.get_def(aiming).get("target", "") == "business")
	city_view.target_mode = lot_aim
	city_view.block_aim = aiming != "" and not lot_aim
	city_view.valid_slots.clear()
	if _extorting():
		for t in extort_area.picks:
			mark.call(t["block_id"], t["slot"])
		if not extort_area.is_full():
			city_view.valid_slots = extort_area.valid.duplicate()
		else:                    ## out of actions: only what's painted stays lit
			for t in extort_area.picks:
				if not city_view.valid_slots.has(t["block_id"]):
					city_view.valid_slots[t["block_id"]] = [] as Array[int]
				city_view.valid_slots[t["block_id"]].append(t["slot"])
	elif lot_aim:
		for block: Block in GameState.grid.blocks.values():
			var valid: Array[int] = []
			for i in block.businesses.size():
				if _lot_problem(aiming, block, i) == "":
					valid.append(i)
			city_view.valid_slots[block.block_id] = valid
	city_view.marked_slots = marked
	city_view.marked_blocks = marked_blocks
	_show_orders()
	_paint_overlay()
	city_view.redraw_all()


## The plan on the map. Lines are only for what's picked: an order, or the
## gangster, crew or boss carrying it out.
func _show_orders() -> void:
	city_view.orders.set_plan(TurnManager.pending_orders, GameState.current_turn)
	city_view.orders.pick(_picked_orders())
	city_view.gang.refresh(_picked_people(), aiming != "")
	var route := patrol_path.duplicate()
	var next := aiming == "patrol" and not _drawing and _hot_block != null and _lot_problem("patrol", _hot_block, 0) == "" \
			and not route.has(_hot_block.block_id)
	if next:
		route.append(_hot_block.block_id)
	city_view.orders.sketch(route, next)


func _picked_orders() -> Array:
	var page := pane.page
	var all := TurnManager.pending_orders
	match page["kind"]:
		"order":
			return [all[page["index"]]] if page["index"] < all.size() else []
		"boss":
			return all.filter(TurnManager.is_money_order)
		"crew":
			var crew := _picked_crew()
			return all.filter(func(o): return crew != null and not TurnManager.is_money_order(o) and o.get("crew_id", "") == crew.crew_id)
		"person":
			return all.filter(func(o): return o.get("gangster_id", -1) == page["id"])
	return []


# ---------------------------------------------------------------- overlays

func _set_overlay(id: String) -> void:
	overlay = "turf" if id == overlay else id
	_refresh_map()


## Colour the blocks for the chosen overlay. Territory is the city's own paint.
func _paint_overlay() -> void:
	top_bar.set_overlay(overlay)
	city_view.show_turf = overlay == "turf"
	city_view.block_tint = {}
	_legend.text = {"heat": "Red: police trouble you're making.  Blue: cops you pay.",
		"mood": "Orange: they fear you.  Blue: they like you.",
		"rivals": "Each gang's strongest blocks."}.get(overlay, "")
	_legend.visible = _legend.text != ""
	if overlay == "turf":
		return
	var me := GameState.get_player()
	var planned := {}
	if overlay == "heat":
		for o in TurnManager.pending_orders:
			planned[o.get("block_id", "")] = planned.get(o.get("block_id", ""), 0.0) + ActionSystem.order_heat(o, me)
	for block: Block in GameState.grid.blocks.values():
		var c := Color.TRANSPARENT
		match overlay:
			"heat":
				var h: float = planned.get(block.block_id, 0.0)
				for b in block.businesses:
					if b.racket_id != "" and b.is_controlled_by(me.gang_id):
						h += RacketDefs.get_def(b.racket_id).get("heat", 0.0)
				if h > 0.1:
					c = Color(Deco.RED, clampf(0.25 + h / 20.0, 0.0, 0.75))
				elif me.bribe_tiers.get(block.block_id, 0) > 0:
					c = Color(Deco.BLUE, 0.5)
			"mood":
				var fear: float = block.fear.get(me.gang_id, 0.0)
				var love: float = block.goodwill.get(me.gang_id, 0.0)
				if maxf(fear, love) > 0.02:
					c = Color(Deco.FEAR if fear >= love else Deco.BLUE, clampf(0.2 + maxf(fear, love) * 0.6, 0.0, 0.75))
			"rivals":
				var held := {}
				for b in block.businesses:
					if b.owner_gang_id != "" and b.is_controlled_by(b.owner_gang_id):
						held[b.owner_gang_id] = held.get(b.owner_gang_id, 0) + 1
				var top := ""
				for g in held:
					if top == "" or held[g] > held[top]:
						top = g
				if top != "":
					c = Color(IsoCityView.gang_color(top), clampf(0.25 + 0.5 * held[top] / block.businesses.size(), 0.0, 0.75))
		if c.a > 0.0:
			city_view.block_tint[block.block_id] = c


# ---------------------------------------------------------------- picking things

func _on_page_opened(page: Dictionary, go_there: bool) -> void:
	_stop_aiming()
	_focus_block = ""
	_focus_slot = -1
	personnel.visible = false
	var me := GameState.get_player()
	if page["kind"] == "lot":
		_spare_crew()
		_light(page["block"], page["slot"])
	else:
		city_view.close_card()
		if _picked_crew() != null:
			me.active_crew_idx = me.crews.find(_picked_crew())
	_find_reach()
	_refresh_all()
	speaker.say(_greeting(page))
	var at: Variant = _whereabouts(page) if go_there else null
	if at != null:
		city_view.glide_to(at, maxf(city_view.zoom, 0.7))


## Where on the map a page's building or gangster is, in lots (null for pages
## about anything else).
func _whereabouts(page: Dictionary) -> Variant:
	if page["kind"] == "lot":
		return city_view.lot_centre_units(page["block"], page["slot"])
	var who := _picked_people()
	return city_view.gang.place_of(who[0]) if not who.is_empty() else null


## Who the open page is about, for the faces on the map: person ids, a captain
## before his men, or GangMap.BOSS.
func _picked_people() -> Array:
	if pane.page["kind"] == "boss":
		return [GangMap.BOSS]
	var crew := _picked_crew()
	if crew == null:
		return []
	return [pane.page["id"]] if pane.page["kind"] == "person" else crew.people().map(func(g): return g.person_id)


## What the person on a page says as it opens ({} for pages about no one).
func _greeting(page: Dictionary) -> Dictionary:
	match page["kind"]:
		"boss":
			return Dialogue.boss_greeting()
		"crew":
			return Dialogue.greeting(_picked_crew().captain.person()) if _picked_crew() != null else {}
		"person":
			return Dialogue.greeting(GameState.population.get_person(page["id"]))
		"lot":
			var b: Business = page["block"].businesses[page["slot"]]
			if b.status != Business.Status.DESTROYED:
				return Dialogue.greeting(Dialogue.speaker_for(b), b)
	return {}


## Light a lot on the map. The pane shows its details, so the map's own card stays away.
func _light(block: Block, slot: int) -> void:
	city_view.inspect(block, slot, "")
	city_view._card.visible = false


## With a building picked, work goes to a crew that still has actions.
func _spare_crew() -> void:
	var me := GameState.get_player()
	if me.active_crew() == null or me.active_crew().actions_left > 0:
		return
	for i in me.crews.size():
		if me.crews[i].actions_left > 0:
			me.active_crew_idx = i
			return


func _find_reach() -> void:
	var me := GameState.get_player()
	_reach = CrewSystem.reachable_blocks(me, me.active_crew()) if me.has_crews() else {}


func _focus_lot(block_id: String, slot: int) -> void:
	_focus_block = block_id
	_focus_slot = slot
	_refresh_map()


# ---------------------------------------------------------------- the map

func _on_map_input(event: InputEvent) -> void:
	if _extorting():
		if not extort_area.handle_input(event) and event is InputEventMouseMotion:
			_hover_at(event.position)
		return
	if event is InputEventMouseMotion:
		if _pressed:
			if not _dragged and _press_at.distance_to(event.position) > CLICK_SLOP:
				_dragged = true
				_drawing = aiming == "patrol"
				if _drawing:
					_draw_patrol(_press_at, event.position)
					return
				city_view.pan_by(event.position - _press_at)
			elif _drawing:
				_draw_patrol(event.position - event.relative, event.position)
			elif _dragged:
				city_view.pan_by(event.relative)
		else:
			_hover_at(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pressed = true
				_dragged = false
				_press_at = event.position
			elif _pressed:
				_pressed = false
				if _drawing:
					_drawing = false
					_refresh_map()
				elif not _dragged:
					_click(event.position, event.global_position)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_stop_aiming()


## Holding the button down draws a patrol: each block the mouse crosses joins
## the route, and going back over the last one rubs it out.
func _draw_patrol(from: Vector2, to: Vector2) -> void:
	var steps := maxi(1, int(ceil(from.distance_to(to) / 20.0)))
	var before := patrol_path.duplicate()
	for k in steps + 1:
		var hit := city_view.pick(from.lerp(to, float(k) / steps))
		var block: Block = hit["block"]
		if block == null:
			continue
		if patrol_path.size() > 1 and patrol_path[-2] == block.block_id:
			patrol_path.pop_back()
		elif not patrol_path.has(block.block_id) and _lot_problem("patrol", block, 0) == "":
			patrol_path.append(block.block_id)
	if patrol_path != before:
		_refresh_dialog()
		_refresh_map()


func _click(at: Vector2, screen_at: Vector2) -> void:
	var hit := city_view.pick(at)
	var block: Block = hit["block"]
	if aiming != "":
		if block != null:
			_aim_at(block, hit["slot"], screen_at)
		return
	var face := city_view.gang.at(at)
	if not face.is_empty():
		pane.open(_page_for(face), true)
		return
	var pid := city_view.person_under_mouse()
	if pid >= 0:
		pane.open({"kind": "person", "id": pid}, true)
	elif block != null and hit["slot"] >= 0:
		pane.open({"kind": "lot", "block": block, "slot": hit["slot"]}, true)
	elif pane.page["kind"] != "idle":
		pane.open({"kind": "idle"})


## Clicking a face picks him, ready for orders: Francie, a captain with his
## crew, or a gangster on his own.
func _page_for(face: Dictionary) -> Dictionary:
	if face["who"] == GangMap.BOSS:
		return {"kind": "boss"}
	if face["captain"]:
		return {"kind": "crew", "index": face["crew"]}
	return {"kind": "person", "id": face["who"]}


func _hover_at(at: Vector2) -> void:
	var face := city_view.gang.at(at) if aiming == "" else {}
	if city_view.gang.hover(face):
		_set_hot(null, -1)
		_tag.text = city_view.gang.describe(face) if not face.is_empty() else ""
		_tag.visible = _tag.text != ""
		city_view.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not face.is_empty() else (Control.CURSOR_CROSS if aiming != "" else Control.CURSOR_ARROW)
	if not face.is_empty():
		return
	var hit := city_view.pick(at)
	_set_hot(hit["block"], hit["slot"])


func _set_hot(block: Block, slot: int) -> void:
	if block == _hot_block and slot == _hot_slot:
		return
	_hot_block = block
	_hot_slot = slot
	_tag.text = _hover_text(block, slot)
	_tag.visible = _tag.text != ""
	_refresh_map()


func _hover_text(block: Block, slot: int) -> String:
	if block == null:
		return ""
	var target: String = ActionCatalog.get_def(aiming).get("target", "") if aiming != "" else ""
	var name := "Block %s" % block.block_id.replace(",", "-")
	if target == "block" or target == "path":
		var why := _lot_problem(aiming, block, 0)
		return name if why == "" else "%s.  %s" % [name, why]
	if slot < 0:
		return ""
	var b: Business = block.businesses[slot]
	if aiming != "":
		var why := _lot_problem(aiming, block, slot)
		return b.display_name if why == "" else "%s.  %s" % [b.display_name, why]
	return "%s.  %s" % [b.display_name, DetailPane.standing(b)[0]]


# ---------------------------------------------------------------- giving orders

## An action from the menu. With a building picked it goes there at once;
## otherwise the next click on the map says where.
func _on_action_picked(id: String) -> void:
	if id == aiming:
		_stop_aiming()
		return
	_stop_aiming()
	var page := pane.page
	var lot: Array = [page["block"], page["slot"]] if page["kind"] == "lot" else []
	var why := _cannot(id, lot)
	if why != "":
		_notice(why)
		return
	_find_reach()
	if id == "extort":
		_begin_extort([{"block_id": lot[0].block_id, "slot": lot[1]}] if not lot.is_empty() else [])
		return
	if not lot.is_empty():
		_aim_at(lot[0], lot[1], get_global_mouse_position(), id)
		return
	_arm(id)


## The action is chosen; the map now takes clicks for its target.
func _arm(id: String) -> void:
	aiming = id
	action_menu.set_active(id)
	city_view.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_refresh_dialog()
	_refresh_map()


func _stop_aiming() -> void:
	if aiming == "":
		return
	aiming = ""
	_draft = {}
	dialog.people = 1
	_drawing = false
	patrol_path.clear()
	extort_area.end()
	action_menu.set_active("")
	city_view.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_refresh_dialog()
	_refresh_map()


## The dialogue while an order is being given: what to click, or the order to confirm.
func _refresh_dialog() -> void:
	if aiming == "":
		dialog.visible = false
		return
	speaker.clear()              ## the greeting makes way
	var order := _order_so_far()
	if not order.is_empty():
		dialog.show_order(order, null if TurnManager.is_money_order(order) else GameState.get_player().active_crew(), _free_cash())
		return
	var text := "%s: pick a building" % ActionCatalog.action_name(aiming)
	match ActionCatalog.get_def(aiming).get("target", ""):
		"selection": text = "Extort: paint over the shops to squeeze"
		"path": text = "Patrol: draw a route over the blocks"
		"block": text = "%s: pick a block" % ActionCatalog.action_name(aiming)
	dialog.ask(Deco.order_icon({"action": aiming}), text)


## The order as it stands, with the people and the hour chosen in the dialogue
## ({} while it has no target).
func _order_so_far() -> Dictionary:
	var o := {}
	if _extorting():
		var picks: Array = extort_area.picks.duplicate()
		if not picks.is_empty():
			o = {"type": "extort", "targets": picks, "block_id": picks[0]["block_id"], "crew_id": ""}
	elif aiming == "patrol":
		if not patrol_path.is_empty():
			o = {"type": "act", "action": "patrol", "block_id": patrol_path[0], "path": patrol_path.duplicate(), "crew_id": ""}
	else:
		o = _draft.duplicate()
	if o.is_empty():
		return o
	o["mode"] = dialog.mode if ActionCatalog.uses_mode(aiming) else "loud"
	if not TurnManager.is_money_order(o):
		var crew := GameState.get_player().active_crew()
		var least := CrewSystem.base_cost(o)
		o["cost"] = clampi(dialog.people, least, CrewSystem.mob_room(crew, least))
		## The man who'll lead it, so the odds shown are his: the one whose page
		## is open, or else the best suited.
		if pane.page["kind"] == "person" and CrewSystem.member(crew, pane.page["id"]) != null:
			o["gangster_id"] = pane.page["id"]
		elif crew != null:
			o["gangster_id"] = CrewSystem.best_for(crew, TurnManager.order_key(o), CrewSystem.order_load(TurnManager.pending_orders, crew.crew_id))
	return o


func _confirm_aim() -> void:
	var order := _order_so_far()
	if not order.is_empty():
		_plan(order)


## An order with everything but a yes: show it in the dialogue.
func _ask(order: Dictionary) -> void:
	_draft = order
	_arm(order["action"])
	if order.has("slot"):       ## don't let the dialogue hide the building it is about
		var block: Block = GameState.grid.blocks[order["block_id"]]
		var at := city_view.global_position + city_view.lot_screen(block, order["slot"])
		if dialog.get_global_rect().grow(40).has_point(at):
			city_view.glide_to(city_view.lot_centre_units(block, order["slot"]), city_view.zoom)


## Aim the armed order (or `id`) at this lot or its block.
func _aim_at(block: Block, slot: int, screen_at: Vector2, id := aiming) -> void:
	var why := _lot_problem(id, block, slot)
	if why != "":
		_notice(why)
		return
	if id == "patrol":
		if not patrol_path.is_empty() and patrol_path.back() == block.block_id:
			return
		patrol_path.append(block.block_id)
		_refresh_dialog()
		_refresh_map()
		return
	var order := _order(id, block, slot)
	var options := ActionSystem.options_for(id, block, slot, GameState.get_player())
	if options.is_empty():
		_ask(order)
		return
	_waiting = order
	_options.clear()
	for i in options.size():
		var opt: Dictionary = options[i]
		var broke: bool = opt["cost"] > _free_cash()
		_options.add_item(opt["label"], i)
		_options.set_item_metadata(i, opt["id"])
		var greased: bool = opt["id"] == "grease" and TurnManager.grease_left() <= 0
		_options.set_item_disabled(i, opt["disabled"] or broke or greased)
		_options.set_item_tooltip(i, opt["tip"] + ("\nNot enough cash." if broke else ("\nAlready done this week." if greased else "")))
	_options.position = Vector2i(screen_at) + Vector2i(8, 8)
	_options.reset_size()
	_options.popup()


func _order(id: String, block: Block, slot: int) -> Dictionary:
	var o := {"type": "act", "action": id, "block_id": block.block_id, "crew_id": ""}
	if ActionCatalog.get_def(id).get("target", "") == "business":
		o["slot"] = slot
		o["label"] = block.businesses[slot].display_name
		if id in ["open_business", "upgrade"]:
			o["price"] = _price(id, block, slot)
	return o


func _on_option_chosen(i: int) -> void:
	if _waiting.is_empty():
		return
	var order := _waiting.duplicate()
	order["option"] = _options.get_item_metadata(_options.get_item_index(i))
	_waiting = {}
	_ask(order)


## Put an order in the week's plan; its card flies from the map to the stack.
## With one gangster picked, he is the one who goes.
func _plan(order: Dictionary) -> void:
	if pane.page["kind"] == "person" and _picked_crew() != null and not TurnManager.is_money_order(order):
		order["gangster_id"] = pane.page["id"]
	if ActionSystem.order_cost(order, GameState.get_player()) > _free_cash():
		_notice("Not enough cash for that this week.")
		return
	if not TurnManager.queue_order(order):
		_notice("Already in this week's plan." if TurnManager.is_money_order(order) else "Not enough actions left for that.")
		return
	_stop_aiming()
	if pane.page["kind"] == "lot":
		_spare_crew()
		_find_reach()
	_refresh_all()
	var spot := DetailPane.order_lot(order)
	if not spot.is_empty():
		var at := city_view.lot_screen(spot[0], spot[1]).clamp(Vector2.ZERO, city_view.size)
		order_bar.land(city_view.global_position + at)
	speaker.say(Dialogue.accepted(order))


# ---------------------------------------------------------------- extortion

func _on_extort_pressed() -> void:
	_find_reach()
	_begin_extort([])


func _extorting() -> bool:
	return extort_area.visible


## Paint the order over the businesses to lean on: one action covers
## CrewDefs.EXTORT_PER_ACTION of them.
func _begin_extort(start_with: Array) -> void:
	var me := GameState.get_player()
	var crew := me.active_crew()
	var planned := {}
	for o in TurnManager.pending_orders:
		for t in o.get("targets", []):
			planned["%s|%d" % [t["block_id"], t["slot"]]] = true
	var valid := {}
	for block: Block in GameState.grid.blocks.values():
		var slots: Array[int] = []
		for i in block.businesses.size():
			if TurnManager.extort_valid(block, i, me.gang_id, _reach) and not planned.has("%s|%d" % [block.block_id, i]):
				slots.append(i)
		if not slots.is_empty():
			valid[block.block_id] = slots
	if valid.is_empty():
		_notice("Nothing in reach to squeeze. Take a whole block, or get the crew a car.")
		return
	aiming = "extort"
	action_menu.set_active("extort")
	city_view.mouse_default_cursor_shape = Control.CURSOR_CROSS
	extort_area.begin(valid, start_with, (crew.actions_left if crew != null else me.actions_remaining()) * CrewDefs.EXTORT_PER_ACTION)


# ---------------------------------------------------------------- the week

## Carry out the plan; or, while the week is being talked through, get on to its end.
func _start_week() -> void:
	if _reporting:
		speaker.skip()
		return
	_stop_aiming()
	personnel.visible = false
	## A plan that could finish you is read back once before it goes ahead.
	if pane.page["kind"] != "danger" and HeatSystem.danger(GameState.get_player(), TurnManager.pending_orders) != "":
		pane.open({"kind": "danger"})
		return
	var before := WatchStage.looks_now()
	var week := _resolve_week()
	city_view.stage.hold(week["results"], before)
	_show_week(week)


## Carry out the plan. Returns what the week did to the outfit, and the news.
func _resolve_week() -> Dictionary:
	var me := GameState.get_player()
	var before := _tally(me)
	var week := GameState.current_turn + 1
	_heat_news.clear()
	TurnManager.end_turn()
	var after := _tally(me)
	var out := {"week": week, "results": WeekClock.arrange(TurnManager.last_results + _heat_news, week)}
	for k in after:
		out[k] = after[k] - before[k]
	return out


static func _tally(me: GangData) -> Dictionary:
	var t := {"cash": me.cash, "heat": me.heat, "blocks": 0, "businesses": 0}
	for block: Block in GameState.grid.blocks.values():
		t["blocks"] += int(TerritorySystem.is_fully_controlled(block, me.gang_id))
		for b in block.businesses:
			t["businesses"] += int(b.is_controlled_by(me.gang_id))
	return t


## The week happening, in the order it happened (WeekClock): the camera goes to each thing in turn, the men on it
## are seen doing it (WatchStage), and everyone involved says how it went, over
## the place. Then the newspaper.
func _show_week(result: Dictionary) -> void:
	pane.last_week = result
	pane.open({"kind": "week"})
	var lines: Array = []
	for r in result["results"]:
		if r.get("action", "") == "event":
			lines.append({"result": r, "block_id": r.get("block_id", ""), "slot": r.get("slot", -1), "silent": true, "text": ""})
		else:
			lines.append_array(Dialogue.scene(r))
	_scene = []
	_now = WeekClock.FIRST - 1.0
	if lines.is_empty():
		_end_week()
		return
	_view_before = [city_view.units_at(city_view.size * 0.5), city_view.zoom]
	_set_hot(null, -1)
	_set_reporting(true)
	city_view.hold_hour(_now)
	week_dial.put(_now)
	speaker.play(lines)


func _set_reporting(on: bool) -> void:
	_reporting = on
	_hush.visible = on
	order_bar.set_skipping(on)
	city_view.gang.visible = not on          ## the men on each job are shown doing it instead
	for c: Control in [action_menu, crew_row, _goal]:       ## nothing to do with them meanwhile, and they cover the map
		c.modulate.a = 0.0 if on else 1.0
	if not on:
		event_card.clear()
		week_dial.clear()


## A line of the week's report. When it starts something new, the clock runs on
## to its hour while the camera travels: a glide to somewhere near, or up over
## the city and down again when a lot of time goes by. The words are held back
## until the deed is done.
func _go_and_see(line: Dictionary) -> void:
	var here := [line["result"], GameState.grid.blocks.get(line["block_id"]), line["slot"]]
	if _same_scene(here, _scene):
		return
	var fresh: bool = _scene.is_empty() or not is_same(_scene[0], here[0])
	_scene = here
	var gone: float = maxf(0.0, here[0].get("at", _now) - _now) if fresh else 0.0
	var clock := _pass_time(gone)
	var block: Block = here[1]
	var slot: int = here[2]
	_focus_lot("", -1)
	if fresh:
		event_card.clear()
		var title := func(): event_card.show_scene(here[0], _place_name(block, slot) if block != null else "")
		if _passing != null:
			_passing.tween_callback(title)
		else:
			title.call()
	var ready := 0.0
	if block == null:                      ## nowhere in particular: the whole city
		city_view.stage.clear_men()
		ready = maxf(clock, city_view.overlook(clock)) + 0.3
	else:
		var at := city_view.stage.focus(here[0], block, slot)
		var talk := speaker.time_left(func(l): return l["block_id"] == block.block_id and l["slot"] == slot and is_same(l["result"], here[0]))
		var travel := maxf(city_view.travel_secs(at), clock + (LANDING if gone >= LONG else 0.0))
		ready = maxf(city_view.stage.act(here[0], block, slot, travel * 0.6 if gone < LONG else travel - 0.6), travel)
		city_view.visit(at, ready - travel + talk, travel, clampf(gone / 48.0, 0.0, 1.0), WatchStage.closeness(here[0]))
	if not line.get("silent", false):
		speaker.wait(ready)
		return
	speaker.wait(INF)
	_passing = create_tween() if _passing == null else _passing
	_passing.tween_interval(maxf(0.01, ready - clock))
	_passing.tween_callback(_put_to_boss.bind(here[0]))


const LONG := 16.0                     ## hours from which the camera goes up to watch time pass
const LANDING := 1.0                   ## seconds it takes to come down after the clock has stopped
const FLICKERS := 3                    ## nights seen go by at most, however many there were


## A key event's turn: everything waits for the boss to decide (events with choices).
func _put_to_boss(result: Dictionary) -> void:
	event_card.finish()
	if has_method("decide"):
		await call("decide", result.get("event", {}))
	if _reporting and speaker.is_playing() and is_same(speaker.line.get("result"), result):
		speaker.next()


## Run the clock on by this many hours, and the light with it: day and night
## go past fast. Returns how many seconds it takes.
func _pass_time(gone: float) -> float:
	if _passing != null:
		_passing.kill()
		_passing = null
	if gone < 0.1:
		return 0.0
	var from := _now
	var to := from + gone
	var days := int(gone / 24.0)
	## The light leaves out the days there isn't time to show; it still ends on the right hour.
	var light_from := from + (days - mini(days, FLICKERS - 1)) * 24.0
	var secs := 0.5 + gone * 0.05 if gone < LONG else 1.0 + 0.65 * (to - light_from) / 24.0
	_passing = create_tween()
	_passing.tween_method(func(t: float):
		_now = lerpf(from, to, t)
		city_view.hold_hour(lerpf(light_from, to, t), t < 1.0)
		week_dial.put(_now, get_process_delta_time() if t < 1.0 else 0.0), 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return secs


static func _place_name(block: Block, slot: int) -> String:
	var hood := GameState.population.district_of(block.block_id)
	var where: String = PopulationDefs.district_name(hood) if hood != "" else ""
	var shop := block.businesses[slot].display_name if slot >= 0 and slot < block.businesses.size() else ""
	return ", ".join([shop, where].filter(func(t): return t != ""))


static func _same_scene(a: Array, b: Array) -> bool:
	return not b.is_empty() and is_same(a[0], b[0]) and a[1] == b[1] and a[2] == b[2]


## Where the words hang while the week plays: [point, room to stay in], for SpeakerPane.spot.
func _over_the_scene() -> Array:
	if not _reporting or _scene.is_empty() or _scene[1] == null:
		return []
	var block: Block = _scene[1]
	var top: Vector2
	if _scene[2] >= 0:
		top = city_view.lot_top(block, _scene[2])
	else:
		var c := city_view.block_centre_units(block)
		top = city_view.world(c.x, c.y)
	return [city_view.global_position + city_view.to_screen(top), city_view.get_global_rect().grow(-EDGE)]


## The week is over: hand the screen to the newspaper.
func _end_week() -> void:
	if _passing != null:
		_passing.kill()
	_passing = null
	_now = -1.0
	_set_reporting(false)
	speaker.clear()
	_scene = []
	city_view.stage.clear()
	if not _view_before.is_empty():
		city_view.look_at_units(_view_before[0], _view_before[1])
		_view_before = []
	city_view.let_time_go()
	await _decide_all("week")
	planning.visible = false
	paper.present(pane.last_week, city_view)


func _plan_next_week() -> void:
	if GameState.get_player().is_eliminated:
		ending.present()
		return
	planning.visible = true
	pane.open({"kind": "idle"})
	_decide_all("desk")


# ---------------------------------------------------------------- choices

## Put an event to the player and wait for the answer. Whatever is showing the
## week can await this when the event's hour comes; one already answered returns
## at once, and _end_week() asks any that were passed over, so none can be skipped.
func decide(e: Dictionary) -> void:
	if choice.visible or not GameState.events.waiting(e):
		return
	var me := GameState.get_player()
	var cash := me.cash
	var heat := me.heat
	choice.ask(e)
	var out: Array = await choice.answered
	if e["when"] == "week":               ## it's part of the week the notes sum up
		pane.last_week["cash"] += me.cash - cash
		pane.last_week["heat"] += me.heat - heat
	_refresh_all()
	var spot := DetailPane.order_lot(out[1]) if not out[1].is_empty() else []
	if not spot.is_empty():
		order_bar.land(city_view.global_position + city_view.lot_screen(spot[0], spot[1]).clamp(Vector2.ZERO, city_view.size))


## Everything waiting for this moment ("week" or "desk"), one after another.
func _decide_all(when: String) -> void:
	var e := GameState.events.next(when)
	while not e.is_empty():
		await decide(e)
		e = GameState.events.next(when)


func _new_game() -> void:
	TurnManager.reset()
	get_tree().reload_current_scene()       ## _ready builds a new city


func _on_heat_event(gang_id: String, log: Dictionary) -> void:
	var g: GangData = GameState.get_gang(gang_id)
	var who := "You" if gang_id == GameState.player_gang_id else (g.display_name if g else gang_id)
	var news: Array = []
	if log.get("indicted", false):
		news.append("%s: indicted." % who)
	if log.get("raided", false):
		news.append("%s: raided by police (capos lost: %d)." % [who, log.get("capos_lost", 0)])
	if log.get("attrition_lost", 0) > 0:
		news.append("%s: lost %d hoods to arrests." % [who, log["attrition_lost"]])
	for text in news:
		_heat_news.append({"gang_id": gang_id, "text": text, "block_id": "", "ok": false, "police": true})
	if gang_id == GameState.player_gang_id:
		## In the order they were added above.
		var kinds := ["indicted", "raided", "arrested"].filter(func(k): return log.get("attrition_lost", 0) > 0 if k == "arrested" else log.get(k, false))
		for i in kinds.size():
			var hq := Goals.headquarters()
			var where: Array = log.get("raided_lot", []) if kinds[i] == "raided" else ([hq[0].block_id, hq[1]] if not hq.is_empty() else [])
			_heat_news[_heat_news.size() - kinds.size() + i].merge({"action": "police", "outcome": kinds[i], "where": where,
				"people": log.get("arrested_ids", []) if kinds[i] == "arrested" else []})


# ---------------------------------------------------------------- the rest

## A short message over the map that fades after a few seconds.
func _notice(message: String) -> void:
	_notice_box.text = message
	_notice_box.visible = true
	_notice_box.offset_left = -Deco.SIDE_W * 0.5
	_notice_box.offset_right = _notice_box.offset_left
	if _notice_tween != null:
		_notice_tween.kill()
	_notice_box.modulate.a = 1.0
	_notice_tween = create_tween()
	_notice_tween.tween_interval(3.0)
	_notice_tween.tween_property(_notice_box, "modulate:a", 0.0, 0.6)


func _toggle_personnel() -> void:
	_stop_aiming()
	if personnel.visible:
		personnel.visible = false
	else:
		personnel.open()
	_refresh_all()


func _on_menu_action(id: String) -> void:
	match id:
		"resume": pane.open({"kind": "idle"})
		"start_anyway": _start_week()
		"sound": AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
		"cycle": city_view.set_cycle(not city_view.cycle_on)
		"fit": city_view.fit_city()
		"gear": _toggle_personnel()
		"quit": get_tree().quit()
	pane.refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if ending.visible:
		return
	if _reporting or not planning.visible:       ## only one way to go: on
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			if _reporting:
				speaker.skip()
			else:
				paper.close()
			get_viewport().set_input_as_handled()
		return
	var me := GameState.get_player()
	match event.keycode:
		KEY_P:
			_toggle_personnel()
		KEY_TAB:
			pane.next_tab()
		KEY_ENTER, KEY_KP_ENTER:
			if personnel.visible:
				return
			if aiming != "":
				_confirm_aim()
			else:
				_start_week()
		KEY_ESCAPE:
			if personnel.visible:
				_toggle_personnel()
			elif aiming != "":
				_stop_aiming()
			elif pane.tab != "details":
				pane.open_tab("details")
			elif pane.page["kind"] == "idle":
				pane.open({"kind": "menu"})
			else:
				pane.open({"kind": "idle"})
		KEY_1:
			pane.open({"kind": "boss"})
		KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			var i: int = event.keycode - KEY_2
			if i >= me.crews.size():
				return
			pane.open({"kind": "crew", "index": i})
		_:
			return
	get_viewport().set_input_as_handled()
