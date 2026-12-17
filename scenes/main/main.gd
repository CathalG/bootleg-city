extends Control
## V1 UI, laid out as a 1920s office desk (all drawn in code, see HudStyle):
##   ledger strip - your outfit's cash, weekly income, heat, actions (tallies), territory, rivals, date
##   planner      - the city map, lying in a leather planner on the desk
##   index cards  - the action buttons (1-6), this week's orders as slips, the End Week stamp (Enter)
##   ledger book  - Block / Last week / Rivals tabs, toggled with Tab or the Ledger button
## Plan the week: drag across blocks to select them, then queue orders.
## Nothing resolves until End Week.

const DESK := 12.0          ## wood showing between things on the desk
const TOP_H := 58.0         ## ledger strip
const BOTTOM_H := 70.0      ## the row of cards along the front of the desk
const DRAWER_W := 360.0
const RINGS := 14.0         ## room above the planner for its binder rings

var selected_block: Block = null              ## primary block (info panel, single-target orders)
var selected_blocks: Array[Block] = []        ## everything inside the drag square
var hover_block_id: String = ""               ## block highlighted from a list entry
var hover_slot_idx := -1                      ## slot highlighted from a list entry (-1: whole block)

var target_kind := ""                         ## "", "soften" or "siege": waiting for a click on one business
var target_action = 0
var target_button: Button = null
var target_label := ""
var _hot_block: Block = null                  ## block under the mouse
var _hot_slot := -1

var _dragging := false
var _drag_removing := false
var _drag_button := 0
var _base_selection: Array[Block] = []
var _drag_start := Vector2.ZERO
var _drag_now := Vector2.ZERO

var city_view: IsoCityView
var heat_entries: Array = []        ## heat/raid news gathered while a turn resolves
var results: Array = []             ## last turn's results (copied from TurnManager + heat news)

# --- HUD widgets
var desk: ColorRect
var planner: HudStyle.PlannerFrame
var top_bar: PanelContainer
var bottom_bar: PanelContainer
var drawer: TabContainer
var cash_label: Label
var net_label: Label
var heat_meter: HudStyle.HeatMeter
var heat_label: Label
var pips: HudStyle.ActionPips
var actions_label: Label
var territory_label: Label
var muscle_label: Label
var rivals_box: HBoxContainer
var week_label: Label
var date_label: Label
var btn_details: Button

var btn_extort: Button
var btn_siege: Button
var btn_intimidate: Button
var btn_assault: Button
var btn_trash: Button
var btn_bribe: Button
var btn_end_turn: Button
var orders_box: HBoxContainer
var orders_hint: Label

var status_label: Label             ## what is under the mouse, just above the bottom bar
var notice_label: Label             ## short-lived messages ("Out of actions")
var _notice_tween: Tween
var summary_panel: PanelContainer   ## "Week 4 in review" banner after End Week
var summary_label: RichTextLabel
var _summary_tween: Tween

var info_label: RichTextLabel       ## drawer: Block tab
var results_list: RichTextLabel     ## drawer: Last week tab, one ruled line per entry
var gang_status_label: RichTextLabel ## drawer: Rivals tab


func _ready() -> void:
	add_child(preload("res://autoload/ScreenCapture.gd").new())   ## F12 / Claude screenshots (debug only)
	GameState.reset_new_game()
	EventBus.heat_event.connect(_on_heat_event)
	theme = HudStyle.make_theme()

	_build_desk()
	_build_city()
	_build_top_bar()
	_build_bottom_bar()
	_build_drawer()
	_build_overlays()
	_set_drawer_open(true)
	_refresh_all()
	city_view.fit_city.call_deferred()   ## once the HUD has laid out, fit the city into the space it leaves


# ---------------------------------------------------------------- build

func _build_desk() -> void:
	desk = ColorRect.new()
	desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/ui/desk_wood.gdshader")
	desk.material = m
	desk.resized.connect(func(): m.set_shader_parameter("rect_size", desk.size))
	add_child(desk)
	planner = HudStyle.PlannerFrame.new()
	planner.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(planner)


func _build_city() -> void:
	city_view = IsoCityView.new()
	city_view.grid = GameState.grid
	city_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	city_view.mouse_filter = Control.MOUSE_FILTER_STOP
	city_view.planner_page = true
	city_view.gui_input.connect(_on_grid_input)
	city_view.mouse_exited.connect(_clear_mouse_hover)
	city_view.view_moved.connect(func():
		if Rect2(Vector2.ZERO, city_view.size).has_point(city_view.get_local_mouse_position()):
			_update_mouse_hover(city_view.get_local_mouse_position()))
	add_child(city_view)


func _stat(caption: String, value: Control, extra: Control = null) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.add_child(HudStyle.caption(caption))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(value)
	if extra != null:
		row.add_child(extra)
	box.add_child(row)
	return box


func _sep() -> VSeparator:
	var s := VSeparator.new()
	var line := StyleBoxLine.new()
	line.color = Color(HudStyle.MARGIN, 0.45)
	line.vertical = true
	line.thickness = 1
	s.add_theme_stylebox_override("separator", line)
	s.add_theme_constant_override("separation", 18)
	return s


func _build_top_bar() -> void:
	top_bar = PanelContainer.new()
	var strip := HudStyle.paper_box(HudStyle.PAPER, true, true, 6)
	top_bar.add_theme_stylebox_override("panel", strip)
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = DESK
	top_bar.offset_right = -DESK
	top_bar.offset_top = DESK
	top_bar.custom_minimum_size.y = TOP_H
	top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(top_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	top_bar.add_child(row)

	var name_label := Label.new()
	name_label.text = GameState.get_player().display_name.to_upper()
	name_label.add_theme_font_override("font", HudStyle.heading())
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.add_theme_color_override("font_color", HudStyle.INK_BLUE)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_label)
	row.add_child(_sep())

	cash_label = HudStyle.figure(20)
	net_label = HudStyle.figure(14)
	net_label.size_flags_vertical = Control.SIZE_SHRINK_END
	var cash := _stat("Cash  ·  per week", cash_label, net_label)
	cash.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(cash)
	row.add_child(_sep())

	heat_meter = HudStyle.HeatMeter.new()
	heat_label = HudStyle.figure(15)
	var heat := _stat("Police heat", heat_meter, heat_label)
	heat.tooltip_text = "Above %d: arrests thin your hoods. Above %d: raids. At %d: indictment, game over.\nHeat cools a little every week; bribes cool it fast." % [ActionDefs.HEAT_LOW_THRESHOLD, ActionDefs.HEAT_MID_THRESHOLD, ActionDefs.HEAT_HIGH_THRESHOLD]
	row.add_child(heat)
	row.add_child(_sep())

	pips = HudStyle.ActionPips.new()
	actions_label = HudStyle.figure(15)
	var acts := _stat("Actions this week", pips, actions_label)
	acts.tooltip_text = "Every order costs one action. Unspent actions are lost at End Week."
	row.add_child(acts)
	row.add_child(_sep())

	territory_label = HudStyle.figure(15)
	var terr := _stat("Territory", territory_label)
	terr.tooltip_text = "Blocks you fully control, and businesses paying you or fronting for you.\nYou can only move into blocks next to ones you fully control."
	row.add_child(terr)
	row.add_child(_sep())

	muscle_label = HudStyle.figure(15)
	row.add_child(_stat("Muscle", muscle_label))
	row.add_child(_sep())

	rivals_box = HBoxContainer.new()
	rivals_box.add_theme_constant_override("separation", 12)
	row.add_child(_stat("Rivals", rivals_box))

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	var when := VBoxContainer.new()
	when.add_theme_constant_override("separation", 0)
	week_label = Label.new()
	week_label.add_theme_font_override("font", HudStyle.heading())
	week_label.add_theme_font_size_override("font_size", 19)
	week_label.add_theme_color_override("font_color", HudStyle.INK)
	week_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	date_label = HudStyle.figure(12, false)
	date_label.add_theme_color_override("font_color", HudStyle.MUTED)
	date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	when.add_child(week_label)
	when.add_child(date_label)
	row.add_child(when)
	row.add_child(_sep())

	btn_details = _hud_button("Ledger", "Open or close the ledger: block, last week, rivals (Tab)")
	btn_details.toggle_mode = true
	btn_details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_details.toggled.connect(_set_drawer_open)
	row.add_child(btn_details)


func _hud_button(text: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE     ## keys stay with the game (WASD, 1-6, Enter)
	return b


func _build_bottom_bar() -> void:
	bottom_bar = PanelContainer.new()
	var front := StyleBoxEmpty.new()     ## the cards lie straight on the desk
	front.content_margin_left = DESK + 2
	front.content_margin_right = DESK + 2
	front.content_margin_top = 8
	front.content_margin_bottom = DESK
	bottom_bar.add_theme_stylebox_override("panel", front)
	bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_bar.custom_minimum_size.y = BOTTOM_H
	bottom_bar.offset_top = -BOTTOM_H
	bottom_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bottom_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	bottom_bar.add_child(row)

	btn_extort = _hud_button("1  Extort", "Lean on every business in the selected block(s) that isn't paying you yet.\nOne action per block. Low heat.")
	btn_siege = _hud_button("2  Attack", "Hit a rival's front with your muscle. Click the button, then the front.")
	btn_intimidate = _hud_button("3  Intimidate", "Soften a business that is holding out. +%d heat." % int(ActionDefs.TABLE[ActionDefs.Action.INTIMIDATE]["heat"]))
	btn_assault = _hud_button("4  Assault", "Rough up a holdout: softens more, small chance to wreck it. +%d heat." % int(ActionDefs.TABLE[ActionDefs.Action.ASSAULT]["heat"]))
	btn_trash = _hud_button("5  Torch", "Trash or torch a business: breaks resistance, often destroys it. +%d heat." % int(ActionDefs.TABLE[ActionDefs.Action.TRASH]["heat"]))
	btn_bribe = _hud_button("6  Bribe", "Pay the police %s: -%d heat at End Week." % [HudStyle.money(ActionDefs.BRIBE_COST), int(ActionDefs.BRIBE_HEAT_REDUCTION)])
	btn_extort.pressed.connect(_on_extort_pressed)
	btn_siege.pressed.connect(func(): _on_target_button(btn_siege, "siege", 0, "Attack"))
	btn_intimidate.pressed.connect(func(): _on_target_button(btn_intimidate, "soften", ActionDefs.Action.INTIMIDATE, "Intimidate"))
	btn_assault.pressed.connect(func(): _on_target_button(btn_assault, "soften", ActionDefs.Action.ASSAULT, "Assault"))
	btn_trash.pressed.connect(func(): _on_target_button(btn_trash, "soften", ActionDefs.Action.TRASH, "Trash"))
	btn_bribe.pressed.connect(_on_bribe_pressed)
	for tb in [btn_siege, btn_intimidate, btn_assault, btn_trash]:
		tb.toggle_mode = true
	for b in [btn_extort, btn_siege, btn_intimidate, btn_assault, btn_trash, btn_bribe]:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size.y = 40
		row.add_child(b)
	row.add_child(_sep())

	var orders := VBoxContainer.new()
	orders.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orders.add_theme_constant_override("separation", 2)
	orders.add_child(HudStyle.caption("This week's orders  ·  click a slip to tear it up", true))
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 32
	orders_box = HBoxContainer.new()
	orders_box.add_theme_constant_override("separation", 4)
	scroll.add_child(orders_box)
	orders.add_child(scroll)
	orders_hint = HudStyle.figure(13, false)
	orders_hint.add_theme_color_override("font_color", HudStyle.ON_WOOD)
	row.add_child(orders)
	row.add_child(_sep())

	btn_end_turn = _hud_button("END OF WEEK", "Stamp the week: resolve every order, collect protection, face the police (Enter)")
	btn_end_turn.custom_minimum_size = Vector2(180, 46)
	btn_end_turn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_end_turn.add_theme_font_override("font", HudStyle.heading())
	btn_end_turn.add_theme_font_size_override("font_size", 19)
	btn_end_turn.add_theme_stylebox_override("normal", HudStyle.stamp_box(HudStyle.INK_RED))
	btn_end_turn.add_theme_stylebox_override("hover", HudStyle.stamp_box(HudStyle.INK_RED.lightened(0.1), true))
	btn_end_turn.add_theme_stylebox_override("pressed", HudStyle.stamp_box(HudStyle.INK_RED.darkened(0.3), true))
	btn_end_turn.add_theme_color_override("font_color", HudStyle.INK_RED)
	btn_end_turn.add_theme_color_override("font_hover_color", HudStyle.INK_RED.darkened(0.2))
	btn_end_turn.add_theme_color_override("font_pressed_color", HudStyle.INK_RED.darkened(0.4))
	btn_end_turn.pressed.connect(_on_end_turn_pressed)
	row.add_child(btn_end_turn)


func _build_drawer() -> void:
	drawer = TabContainer.new()
	drawer.anchor_left = 1.0
	drawer.anchor_right = 1.0
	drawer.anchor_bottom = 1.0
	drawer.offset_left = -DRAWER_W - DESK
	drawer.offset_right = -DESK
	drawer.offset_top = DESK + TOP_H + DESK
	drawer.offset_bottom = -BOTTOM_H
	drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(drawer)

	info_label = _drawer_text("Block")
	var results_page := VBoxContainer.new()
	results_page.name = "Last week"
	results_list = RichTextLabel.new()
	results_list.bbcode_enabled = true
	results_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	results_list.add_theme_font_override("normal_font", HudStyle.typewriter())
	results_list.add_theme_font_size_override("normal_font_size", 14)
	results_list.add_theme_constant_override("line_separation", 6)
	results_list.meta_underlined = false
	results_list.meta_hover_started.connect(func(meta):
		hover_block_id = str(meta)
		hover_slot_idx = -1
		_refresh_grid_colors())
	results_list.meta_hover_ended.connect(func(_meta): _clear_hover())
	var results_tip := Label.new()
	results_tip.text = "Hover an entry to see where it happened."
	results_tip.add_theme_color_override("font_color", HudStyle.MUTED)
	results_tip.add_theme_font_size_override("font_size", 13)
	results_tip.custom_minimum_size.y = HudStyle.RULE_GAP
	results_page.add_child(results_tip)
	results_page.add_child(results_list)
	drawer.add_child(results_page)
	gang_status_label = _drawer_text("Rivals")


func _drawer_text(tab_name: String) -> RichTextLabel:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(label)
	drawer.add_child(scroll)
	return label


func _build_overlays() -> void:
	## Hover line bottom-left above the bar; notices centred above it; the
	## end-of-week summary banner under the top bar.
	status_label = Label.new()
	status_label.anchor_top = 1.0
	status_label.anchor_bottom = 1.0
	status_label.offset_left = DESK + 24
	status_label.offset_top = -BOTTOM_H - 40
	status_label.offset_bottom = -BOTTOM_H - 16
	status_label.add_theme_font_override("font", HudStyle.typewriter())
	status_label.add_theme_font_size_override("font_size", 14)
	var bg := HudStyle.card_box(HudStyle.PAPER_LIGHT, HudStyle.MUTED, 1, 3)
	bg.content_margin_top = 3
	bg.content_margin_bottom = 3
	status_label.add_theme_stylebox_override("normal", bg)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(status_label)

	notice_label = Label.new()
	notice_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	notice_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	notice_label.offset_top = -BOTTOM_H - 84
	notice_label.offset_bottom = -BOTTOM_H - 50
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.add_theme_font_override("font", HudStyle.typewriter(true))
	notice_label.add_theme_font_size_override("font_size", 15)
	var nbg := HudStyle.card_box(Color(0.99, 0.93, 0.55), HudStyle.MANILA_DARK, 1, 5)
	nbg.content_margin_top = 6
	nbg.content_margin_bottom = 6
	notice_label.add_theme_stylebox_override("normal", nbg)
	notice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_label.modulate.a = 0.0
	add_child(notice_label)

	summary_panel = PanelContainer.new()
	## A telegram from the bookkeeper.
	var sbg := HudStyle.card_box(Color(0.96, 0.92, 0.78), HudStyle.MANILA_DARK, 1, 10)
	sbg.border_width_top = 6
	sbg.border_color = HudStyle.INK_BLUE
	sbg.set_content_margin_all(16)
	summary_panel.add_theme_stylebox_override("panel", sbg)
	summary_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	summary_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	summary_panel.offset_top = DESK + TOP_H + RINGS + 30
	summary_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	summary_panel.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_hide_summary())
	summary_label = RichTextLabel.new()
	summary_label.bbcode_enabled = true
	summary_label.fit_content = true
	summary_label.scroll_active = false
	summary_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	summary_label.add_theme_font_override("normal_font", HudStyle.typewriter())
	summary_label.add_theme_font_override("bold_font", HudStyle.typewriter(true))
	summary_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary_panel.add_child(summary_label)
	summary_panel.visible = false
	add_child(summary_panel)


func _set_drawer_open(open: bool) -> void:
	drawer.visible = open
	btn_details.set_pressed_no_signal(open)
	## The planner takes the desk between the ledger strip, the cards and
	## (when open) the ledger book; the city sits inside its leather border.
	var right := DESK + (DRAWER_W + DESK if open else 0.0)
	planner.offset_left = DESK
	planner.offset_top = DESK + TOP_H + DESK + RINGS
	planner.offset_right = -right
	planner.offset_bottom = -BOTTOM_H
	var b := HudStyle.PlannerFrame.BORDER
	city_view.offset_left = planner.offset_left + b
	city_view.offset_top = planner.offset_top + b
	city_view.offset_right = planner.offset_right - b
	city_view.offset_bottom = planner.offset_bottom - b
	planner.queue_redraw()
	city_view.redraw_all()


# ---------------------------------------------------------------- refresh

func _refresh_all() -> void:
	_refresh_card()
	_refresh_grid_colors()
	_refresh_info_panel()
	_refresh_gang_status()
	_refresh_top_bar()
	_refresh_orders_list()
	_refresh_results_list()
	_refresh_buttons()


func _held_counts(gang_id: String) -> Dictionary:
	var blocks := 0
	var businesses := 0
	for block: Block in GameState.grid.blocks.values():
		if TerritorySystem.is_fully_controlled(block, gang_id):
			blocks += 1
		for b in block.businesses:
			if b.is_controlled_by(gang_id):
				businesses += 1
	return {"blocks": blocks, "businesses": businesses}


func _refresh_top_bar() -> void:
	var me := GameState.get_player()
	var flow := TurnManager.income_breakdown(me.gang_id)
	cash_label.text = HudStyle.money(me.cash)
	net_label.text = HudStyle.signed_money(flow["net"])
	net_label.add_theme_color_override("font_color", HudStyle.GOOD if flow["net"] >= 0 else HudStyle.BAD)
	cash_label.get_parent().get_parent().tooltip_text = "Each week:\n  Fronts (legal)      %s\n  Protection (illegal) %s\n  Upkeep              -%s\n  Net                  %s" % [
			HudStyle.money(flow["legal"]), HudStyle.money(flow["illegal"]), HudStyle.money(flow["upkeep"]), HudStyle.signed_money(flow["net"])]

	heat_meter.set_value(me.heat)
	heat_label.text = "%d" % int(round(me.heat))
	pips.set_actions(me.actions_left, me.max_actions())
	actions_label.text = "%d / %d" % [me.actions_left, me.max_actions()]
	var held := _held_counts(me.gang_id)
	territory_label.text = "%d blocks  ·  %d businesses" % [held["blocks"], held["businesses"]]
	muscle_label.text = "%d" % me.total_strength
	week_label.text = "Week %d" % (GameState.current_turn + 1)
	date_label.text = "Mon, " + HudStyle.date_for_turn(GameState.current_turn)

	for c in rivals_box.get_children():
		c.queue_free()
	for gang_id in GameState.gangs:
		var g: GangData = GameState.gangs[gang_id]
		if g.is_player:
			continue
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 4)
		var dot := ColorRect.new()
		dot.color = IsoCityView.gang_color(gang_id)
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := HudStyle.figure(15)
		var their := _held_counts(gang_id)
		l.text = "%d" % their["businesses"]
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(dot)
		chip.add_child(l)
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.tooltip_text = "%s\n%d businesses, %d blocks held\nCash %s  ·  muscle %d  ·  heat %d" % [g.display_name, their["businesses"], their["blocks"], HudStyle.money(g.cash), g.total_strength, int(g.heat)]
		if g.is_eliminated:
			chip.modulate.a = 0.35
		rivals_box.add_child(chip)


func _refresh_buttons() -> void:
	var me := GameState.get_player()
	var no_actions := me.actions_left <= 0
	btn_extort.disabled = no_actions or _targets().is_empty()
	for b in [btn_siege, btn_intimidate, btn_assault, btn_trash]:
		b.disabled = no_actions and target_button != b
	btn_bribe.disabled = no_actions or me.cash < ActionDefs.BRIBE_COST


func _refresh_grid_colors() -> void:
	var me := GameState.player_gang_id
	var marked := {}      ## block_id -> Array[int] of slots with queued orders
	var block_orders := {}
	for o in TurnManager.pending_orders:
		var bid: String = o.get("block_id", "")
		if bid == "":
			continue
		if o.has("slot"):
			if not marked.has(bid):
				marked[bid] = [] as Array[int]
			marked[bid].append(o["slot"])
		else:
			block_orders[bid] = true
	city_view.selected_ids.clear()
	for b in selected_blocks:
		city_view.selected_ids[b.block_id] = true
	city_view.focus_block_id = hover_block_id
	city_view.focus_slot = hover_slot_idx
	city_view.hot_block_id = _hot_block.block_id if _hot_block != null else ""
	city_view.hot_slot = _hot_slot
	city_view.target_mode = target_kind != ""
	city_view.valid_slots.clear()
	if target_kind != "":
		for block: Block in GameState.grid.blocks.values():
			var valid: Array[int] = []
			for i in range(block.businesses.size()):
				if TurnManager.target_valid(block, i, me, target_kind):
					valid.append(i)
			city_view.valid_slots[block.block_id] = valid
	city_view.marked_slots = marked
	city_view.marked_blocks = block_orders
	city_view.redraw_all()


func _refresh_info_panel() -> void:
	if selected_block == null:
		info_label.text = "[b]No block selected.[/b]\n\n[color=#6b5a44]Click a block, or drag across several. Ctrl adds to the selection, right-drag removes.\n\nWheel zooms, middle-drag or WASD pans, Home fits the city, M changes the mood, Tab hides this drawer.[/color]"
		return

	var me := GameState.player_gang_id
	var text := "[font_size=20][b]Block %s[/b][/font_size]\n" % selected_block.block_id
	var population = GameState.get("population")
	if population != null and population.has_method("district_of"):
		var hood: String = population.district_of(selected_block.block_id)
		if hood != "":
			text += "[color=#6b5a44]%s[/color]\n" % PopulationDefs.district_name(hood)
	if selected_blocks.size() > 1:
		text += "[color=#6b5a44]+%d more blocks selected[/color]\n" % (selected_blocks.size() - 1)
	text += "\n"
	var held := 0
	for b in selected_block.businesses:
		if b.is_controlled_by(me):
			held += 1
	text += "You hold [b]%d of %d[/b]" % [held, selected_block.businesses.size()]
	if TerritorySystem.is_fully_controlled(selected_block, me):
		text += "  ·  [color=#21692a]fully controlled[/color]\n"
	elif TerritorySystem.can_operate_in(selected_block, GameState.get_player(), GameState.grid):
		text += "  ·  [color=#21692a]open to you[/color]\n"
	else:
		text += "  ·  [color=#ad2a1f]locked[/color]\n[color=#6b5a44]Take a neighbouring block completely to move in here.[/color]\n"
	text += "Hostility to you: %d%%\n" % int(round(TerritorySystem.hostility_for(selected_block, GameState.get_player(), GameState.grid) * 100.0))
	for i in range(selected_block.businesses.size()):
		var b: Business = selected_block.businesses[i]
		var col := "#%s" % IsoCityView.gang_color(b.owner_gang_id).darkened(0.4).to_html(false)
		var state := ""
		match b.status:
			Business.Status.NEUTRAL: state = "[color=#6b5a44]independent[/color]"
			Business.Status.PAYING: state = "[color=%s]pays %s[/color]" % [col, _gang_short(b.owner_gang_id)]
			Business.Status.FRONT: state = "[color=%s]front, %s[/color] · garrison %d" % [col, _gang_short(b.owner_gang_id), b.garrison_strength]
			Business.Status.RESISTING: state = "[color=#b8601a]holding out[/color] · resist %d%%" % int(round(b.resistance * 100.0))
			Business.Status.DESTROYED: state = "[color=#ad2a1f]destroyed[/color]"
		text += "\n[b]%s[/b]  %s\n[color=#6b5a44]   earns %s, pays %s[/color]" % [BusinessDefs.display_name(b.econ_type), state, HudStyle.money(b.gross_income), HudStyle.money(b.base_protection_revenue)]
	text += "\n\n[color=#6b5a44]Centre: empty (racket site)[/color]"
	info_label.text = text


func _gang_short(gang_id: String) -> String:
	if gang_id == GameState.player_gang_id:
		return "you"
	var g: GangData = GameState.get_gang(gang_id)
	return g.display_name if g else gang_id


func _refresh_gang_status() -> void:
	var text := ""
	for gang_id in GameState.gangs:
		var g: GangData = GameState.get_gang(gang_id)
		var flow := TurnManager.income_breakdown(gang_id)
		var held := _held_counts(gang_id)
		var col := "#%s" % IsoCityView.gang_color(gang_id).darkened(0.4).to_html(false)
		var dead: bool = g.is_eliminated and not g.is_player
		text += "[color=%s][b]%s[/b][/color]%s\n" % [col, g.display_name, "  [color=#6b5a44](wiped out)[/color]" if dead else ""]
		text += "Cash %s  (%s a week)\n" % [HudStyle.money(g.cash), HudStyle.signed_money(flow["net"])]
		text += "[color=#6b5a44]%d businesses  ·  %d blocks  ·  muscle %d  ·  heat %d[/color]\n\n" % [held["businesses"], held["blocks"], g.total_strength, int(round(g.heat))]
	gang_status_label.text = text


func _order_text(o: Dictionary) -> String:
	match o["type"]:
		"extort": return "Extort every non-paying business at %s" % o["block_id"]
		"siege": return "Attack %s at %s" % [o.get("label", "front"), o["block_id"]]
		"soften": return "%s %s at %s" % [ActionDefs.action_name(o["action"]), o.get("label", "business"), o["block_id"]]
		"bribe": return "Bribe the police"
	return "?"


func _order_chip_text(o: Dictionary) -> String:
	match o["type"]:
		"extort": return "Extort %s" % o["block_id"]
		"siege": return "Attack %s" % o["block_id"]
		"soften": return "%s %s" % [ActionDefs.action_name(o["action"]).split("/")[0], o["block_id"]]
		"bribe": return "Bribe"
	return "?"


func _refresh_orders_list() -> void:
	for c in orders_box.get_children():
		orders_box.remove_child(c)
		if c != orders_hint:
			c.queue_free()
	if TurnManager.pending_orders.is_empty():
		orders_hint.text = "No orders yet. Select a block and press 1 to extort it."
		orders_box.add_child(orders_hint)
		return
	for i in TurnManager.pending_orders.size():
		var o: Dictionary = TurnManager.pending_orders[i]
		var chip := _hud_button(_order_chip_text(o) + "  ✕", _order_text(o) + "\nClick to cancel and get the action back.")
		chip.add_theme_font_size_override("font_size", 13)
		var idx := i
		chip.pressed.connect(func(): _on_order_activated(idx))
		var bid: String = o.get("block_id", "")
		var slot: int = o.get("slot", -1)
		chip.mouse_entered.connect(func():
			hover_block_id = bid
			hover_slot_idx = slot
			_refresh_grid_colors())
		chip.mouse_exited.connect(_clear_hover)
		orders_box.add_child(chip)


func _refresh_results_list() -> void:
	if results.is_empty():
		results_list.text = "[color=#6b5a44]Nothing yet: end your first week.[/color]"
		return
	var t := ""
	for r in results:
		var color := HudStyle.MUTED
		if r["gang_id"] == GameState.player_gang_id:
			color = HudStyle.GOOD if r["ok"] else HudStyle.BAD
		var line := "[color=#%s]%s[/color]" % [color.to_html(false), r["text"]]
		if r["block_id"] != "":
			line = "[url=%s]%s[/url]" % [r["block_id"], line]
		t += line + "\n"
	results_list.text = t


func _set_status(text: String) -> void:
	status_label.text = text
	status_label.visible = text != ""


## A short message above the bottom bar that fades after a few seconds.
func _notice(message: String) -> void:
	notice_label.text = message
	notice_label.reset_size()
	notice_label.offset_left = -notice_label.size.x * 0.5
	notice_label.offset_right = notice_label.size.x * 0.5
	if _notice_tween != null:
		_notice_tween.kill()
	notice_label.modulate.a = 1.0
	_notice_tween = create_tween()
	_notice_tween.tween_interval(3.0)
	_notice_tween.tween_property(notice_label, "modulate:a", 0.0, 0.6)


# ---------------------------------------------------------------- hover

func _on_list_hover(list: ItemList, event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var i := list.get_item_at_position(event.position, true)
		var bid := ""
		var slot := -1
		if i >= 0:
			var meta: Dictionary = list.get_item_metadata(i)
			bid = meta["block"]
			slot = meta["slot"]
		if bid != hover_block_id or slot != hover_slot_idx:
			hover_block_id = bid
			hover_slot_idx = slot
			_refresh_grid_colors()


func _clear_hover() -> void:
	if hover_block_id != "" or hover_slot_idx != -1:
		hover_block_id = ""
		hover_slot_idx = -1
		_refresh_grid_colors()


func _clear_mouse_hover() -> void:
	_hot_block = null
	_hot_slot = -1
	_set_status("")
	_refresh_grid_colors()


## Track what is under the mouse: highlights the building, and shows the
## business details in the line above the action buttons.
func _update_mouse_hover(pos: Vector2) -> void:
	var hit := city_view.pick(pos)
	var block: Block = hit["block"]
	var slot: int = hit["slot"]
	if block == _hot_block and slot == _hot_slot:
		return
	_hot_block = block
	_hot_slot = slot
	_set_status(_hover_text(block, slot))
	_refresh_grid_colors()


func _hover_text(block: Block, slot: int) -> String:
	var prefix := ""
	if target_kind != "":
		prefix = "%s: " % target_label
	if block == null:
		return prefix + ("click a business, right-click or Esc to cancel." if target_kind != "" else "")
	if slot < 0:
		return "%sBlock %s" % [prefix, block.block_id]
	var b: Business = block.businesses[slot]
	var text := "%s (block %s): %s" % [BusinessDefs.display_name(b.econ_type), block.block_id, Business.Status.keys()[b.status].capitalize()]
	if b.owner_gang_id != "":
		var g: GangData = GameState.get_gang(b.owner_gang_id)
		text += ", %s" % (g.display_name if g else b.owner_gang_id)
	text += "  earns $%d, pays $%d" % [b.gross_income, b.base_protection_revenue]
	if b.status == Business.Status.RESISTING:
		text += "  resist %.2f" % b.resistance
	if b.status == Business.Status.FRONT:
		text += "  garrison %d" % b.garrison_strength
	if target_kind != "":
		text = prefix + text + ("" if TurnManager.target_valid(block, slot, GameState.player_gang_id, target_kind) else "  [not a valid target]")
	return text


# ---------------------------------------------------------------- building card

## A click (not a drag) on a building opens its card; a click on a street or
## yard closes it.
func _inspect_at(pos: Vector2) -> void:
	var hit := city_view.pick(pos)
	var block: Block = hit["block"]
	var slot: int = hit["slot"]
	if block == null or slot < 0:
		city_view.close_card()
		return
	city_view.inspect(block, slot, _card_text(block, slot))


func _refresh_card() -> void:
	if city_view != null and city_view.inspect_block != null:
		city_view.inspect(city_view.inspect_block, city_view.inspect_slot, _card_text(city_view.inspect_block, city_view.inspect_slot))


func _card_text(block: Block, slot: int) -> String:
	var b: Business = block.businesses[slot]
	var me := GameState.player_gang_id
	var t := "[font_size=20][b]%s[/b][/font_size]\n" % BusinessDefs.display_name(b.econ_type)
	t += "[color=#9aa]Block %s, lot %d  ·  %s[/color]\n\n" % [block.block_id, slot + 1, str(BusinessDefs.TABLE.get(b.econ_type, {}).get("category", "")).capitalize()]
	var owner_name := ""
	if b.owner_gang_id != "":
		var g: GangData = GameState.get_gang(b.owner_gang_id)
		owner_name = g.display_name if g else b.owner_gang_id
	var col := "#%s" % IsoCityView.gang_color(b.owner_gang_id).darkened(0.4).to_html(false)
	match b.status:
		Business.Status.NEUTRAL:
			t += "[b]Independent[/b]: pays nobody\n"
		Business.Status.PAYING:
			t += "[b]Pays protection[/b] to [color=%s]%s[/color]\n" % [col, "you" if b.owner_gang_id == me else owner_name]
		Business.Status.FRONT:
			t += "[b]Front[/b] for [color=%s]%s[/color]  ·  garrison %d\n" % [col, "you" if b.owner_gang_id == me else owner_name, b.garrison_strength]
		Business.Status.RESISTING:
			t += "[color=#b8601a][b]Holding out[/b][/color]  ·  resistance %d%%\n" % int(round(b.resistance * 100.0))
		Business.Status.DESTROYED:
			t += "[color=#ad2a1f][b]Destroyed[/b][/color]: empty lot, rebuilding\n"
	t += "\nEarns [b]$%d[/b] a turn\nProtection [b]$%d[/b] a turn\n" % [b.gross_income, b.base_protection_revenue]
	# Citizens come from the population system (its own branch until merged), so look it up loosely.
	var population = GameState.get("population")
	if population != null:
		t += "\n" + population.describe_business(b.business_id)
	else:
		t += "\n[color=#9aa]People: not modelled yet (owner, staff and residents will appear here).[/color]"
	return t


# ---------------------------------------------------------------- selection

func _block_at(pos: Vector2) -> Block:
	return city_view.pick(pos)["block"]


## Blocks in the grid rectangle from the block where the drag started to the
## block under the mouse now.
func _blocks_in_drag() -> Array[Block]:
	return city_view.blocks_between(_drag_start, _drag_now)


func _update_selection() -> void:
	## Left-drag selects the blocks between the start and the mouse, on top of
	## _base_selection (empty unless Ctrl/Shift was held); right-drag removes them.
	var inside := _blocks_in_drag()
	selected_blocks.clear()
	for b in _base_selection:
		if _drag_removing and inside.has(b):
			continue
		selected_blocks.append(b)
	if not _drag_removing:
		for b in inside:
			if not selected_blocks.has(b):
				selected_blocks.append(b)
	if selected_blocks.is_empty():
		selected_block = null
	elif not _drag_removing and not inside.is_empty():
		selected_block = inside[0]
	elif not selected_blocks.has(selected_block):
		selected_block = selected_blocks[selected_blocks.size() - 1]


func _on_grid_input(event: InputEvent) -> void:
	if target_kind != "":
		_handle_target_input(event)
		return
	if event is InputEventMouseButton and (event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT):
		if event.pressed and not _dragging:
			_dragging = true
			_drag_removing = event.button_index == MOUSE_BUTTON_RIGHT
			_drag_button = event.button_index
			_drag_start = event.position
			_drag_now = event.position
			## Plain click or drag replaces the selection; Ctrl (or Shift)
			## adds to it, and right-drag removes from it.
			var keep: bool = _drag_removing or event.ctrl_pressed or event.shift_pressed or event.meta_pressed
			_base_selection.assign(selected_blocks if keep else [])
			_update_selection()
		elif not event.pressed and event.button_index == _drag_button:
			_dragging = false
			if event.button_index == MOUSE_BUTTON_LEFT and _drag_start.distance_to(event.position) < 6.0:
				_inspect_at(event.position)
		_refresh_grid_colors()
		_refresh_info_panel()
		_refresh_buttons()
		if not selected_blocks.is_empty() and drawer.visible:
			drawer.current_tab = 0
	elif event is InputEventMouseMotion:
		if _dragging:
			_drag_now = event.position
			_update_selection()
			_update_mouse_hover(event.position)
			_refresh_grid_colors()
		else:
			_update_mouse_hover(event.position)


func _handle_target_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_mouse_hover(event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_exit_target_mode()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var hit := city_view.pick(event.position)
			var block: Block = hit["block"]
			if block == null:
				return
			var slot: int = hit["slot"]
			if slot < 0 or not TurnManager.target_valid(block, slot, GameState.player_gang_id, target_kind):
				_on_turn_log("Not a valid target for %s." % target_label)
				return
			var biz: Business = block.businesses[slot]
			var order := {"type": target_kind, "block_id": block.block_id, "slot": slot, "label": BusinessDefs.display_name(biz.econ_type).to_lower()}
			if target_kind == "soften":
				order["action"] = target_action
			if not TurnManager.queue_order(order):
				_on_turn_log("Out of actions this week.")
				return
			_refresh_all()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var hotkeys := {KEY_1: btn_extort, KEY_2: btn_siege, KEY_3: btn_intimidate, KEY_4: btn_assault, KEY_5: btn_trash, KEY_6: btn_bribe}
	if hotkeys.has(event.keycode):
		var b: Button = hotkeys[event.keycode]
		if not b.disabled:
			b.pressed.emit()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		_on_end_turn_pressed()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_TAB:
		_set_drawer_open(not drawer.visible)
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ESCAPE:
		if target_kind != "":
			_exit_target_mode()
			return
		if city_view.inspect_block != null:
			city_view.close_card()
			return
		selected_blocks.clear()
		selected_block = null
		_refresh_grid_colors()
		_refresh_info_panel()
		_refresh_buttons()


# ---------------------------------------------------------------- orders

func _targets() -> Array[Block]:
	var targets: Array[Block] = []
	targets.assign(selected_blocks)
	if targets.is_empty() and selected_block != null:
		targets.append(selected_block)
	return targets


func _on_extort_pressed() -> void:
	## One action per block: the order goes after every business there that is
	## not already paying you.
	_exit_target_mode()
	var queued := 0
	var out_of_actions := false
	var blocked_by_rule := 0
	for block in _targets():
		if not TerritorySystem.can_operate_in(block, GameState.get_player(), GameState.grid):
			blocked_by_rule += 1
			continue
		if TurnManager.extort_targets(block, GameState.player_gang_id).is_empty():
			continue
		if not TurnManager.queue_order({"type": "extort", "block_id": block.block_id}):
			out_of_actions = true
			break
		queued += 1
	if queued == 0:
		if out_of_actions:
			_on_turn_log("Out of actions this week.")
		elif blocked_by_rule > 0:
			_on_turn_log("You can only extort in blocks where you already operate, or next to a block you fully control.")
		else:
			_on_turn_log("Nothing to extort there.")
	elif out_of_actions:
		_on_turn_log("Queued %d block extortions, then ran out of actions." % queued)
	else:
		_on_turn_log("Queued extortion of %d block(s)." % queued)
	_refresh_all()


func _on_target_button(button: Button, kind: String, action, label: String) -> void:
	## Action buttons that need a specific business: click the button, the
	## cursor becomes a crosshair, then click the business on the map.
	if target_button == button:
		_exit_target_mode()
		return
	_exit_target_mode()
	target_kind = kind
	target_action = action
	target_button = button
	target_label = label
	button.set_pressed_no_signal(true)
	city_view.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_on_turn_log("%s: click a business on the map. Right-click or Esc to cancel." % label)
	_set_status(_hover_text(_hot_block, -1))
	_refresh_grid_colors()


func _exit_target_mode() -> void:
	if target_button != null:
		target_button.set_pressed_no_signal(false)
	target_kind = ""
	target_button = null
	target_label = ""
	city_view.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_set_status("")
	_refresh_grid_colors()


func _on_bribe_pressed() -> void:
	if not TurnManager.queue_order({"type": "bribe", "block_id": ""}):
		_on_turn_log("Out of actions this week.")
		return
	_refresh_all()


func _on_order_activated(index: int) -> void:
	TurnManager.cancel_order(index)
	_clear_hover()
	_refresh_all()


func _on_end_turn_pressed() -> void:
	_exit_target_mode()
	heat_entries.clear()
	hover_block_id = ""
	var me := GameState.get_player()
	var before := {"cash": me.cash, "heat": me.heat, "muscle": me.total_strength}
	before.merge(_held_counts(me.gang_id))
	var week := GameState.current_turn + 1
	TurnManager.end_turn()
	results = TurnManager.last_results.duplicate()
	results.append_array(heat_entries)
	_refresh_all()
	if drawer.visible:
		drawer.current_tab = 1
	_show_summary(week, before)


## "Week 3 in review": what changed for you, shown under the top bar until
## clicked or a few seconds pass. The full list is in the drawer's Last week tab.
func _show_summary(week: int, before: Dictionary) -> void:
	var me := GameState.get_player()
	var after := _held_counts(me.gang_id)
	var wins := 0
	var losses := 0
	for r in results:
		if r["gang_id"] == me.gang_id:
			if r["ok"]:
				wins += 1
			else:
				losses += 1
	var dc: int = me.cash - before["cash"]
	var dh: float = me.heat - before["heat"]
	var db: int = after["businesses"] - before["businesses"]
	var dk: int = after["blocks"] - before["blocks"]
	var t := "[center][font_size=13][color=#6b5a44]WEEK %d IN REVIEW[/color][/font_size]\n" % week
	t += "[font_size=18]Cash [b][color=%s]%s[/color][/b]     " % ["#21692a" if dc >= 0 else "#ad2a1f", HudStyle.signed_money(dc)]
	t += "Businesses [b]%s%d[/b]     " % ["+" if db >= 0 else "", db]
	if dk != 0:
		t += "Blocks [b][color=#8a6414]%s%d[/color][/b]     " % ["+" if dk > 0 else "", dk]
	t += "Heat [b][color=%s]%s%d[/color][/b][/font_size]\n" % ["#ad2a1f" if dh > 0.5 else "#21692a", "+" if dh >= 0 else "", int(round(dh))]
	t += "[font_size=13][color=#6b5a44]%d orders went well, %d went badly.  Details: Last week tab.[/color][/font_size][/center]" % [wins, losses]
	summary_label.text = t
	summary_panel.visible = true
	summary_panel.modulate.a = 1.0
	summary_panel.reset_size()
	summary_panel.offset_left = -summary_panel.size.x * 0.5
	summary_panel.offset_right = summary_panel.size.x * 0.5
	if _summary_tween != null:
		_summary_tween.kill()
	_summary_tween = create_tween()
	_summary_tween.tween_interval(6.0)
	_summary_tween.tween_property(summary_panel, "modulate:a", 0.0, 0.8)
	_summary_tween.tween_callback(func(): summary_panel.visible = false)


func _hide_summary() -> void:
	if _summary_tween != null:
		_summary_tween.kill()
	summary_panel.visible = false


func _on_heat_event(gang_id: String, heat_log: Dictionary) -> void:
	var g: GangData = GameState.get_gang(gang_id)
	var who := "You" if gang_id == GameState.player_gang_id else (g.display_name if g else gang_id)
	if heat_log.get("indicted", false):
		heat_entries.append({"gang_id": gang_id, "text": "%s: indicted." % who, "block_id": "", "ok": false})
	if heat_log.get("raided", false):
		heat_entries.append({"gang_id": gang_id, "text": "%s: raided by police (capos lost: %d)." % [who, heat_log.get("capos_lost", 0)], "block_id": "", "ok": false})
	if heat_log.get("attrition_lost", 0) > 0:
		heat_entries.append({"gang_id": gang_id, "text": "%s: lost %d hoods to arrests." % [who, heat_log["attrition_lost"]], "block_id": "", "ok": false})


func _on_turn_log(message: String) -> void:
	_notice(message)
