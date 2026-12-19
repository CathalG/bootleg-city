extends Control
## V1 UI after the mockup Cathal made with ChatGPT (2026-12-17): green leather
## panels in riveted brass frames on a wooden desk. Look and widgets live in
## HudBrass (falls back to code drawing; sprites in assets/art/ui/ take over).
##   top bar      - outfit, cash and weekly net, police heat, actions, territory, muscle, rivals, week card, Ledger
##   map          - the city in a wood-and-brass bezel, compass rose, a tag for the block under the mouse
##   right column - LensPane (2026-12-19): the picked business / person / gangster / racket / order on one
##                  card, then three lenses (Personnel, Businesses, Orders) made of the same cards.
##                  Tab or the Ledger button swaps it for the ledger: Block / Last week / Rivals
##   orders menu  - left column: Night/Day switch, then every action in one flat list grouped by type (ActionMenu)
##   bottom row   - crews, Personnel, a one-line count of this week's orders (they live in the Orders lens), END OF WEEK (Enter)
## Plan the week: drag across blocks to select them, then queue orders.
## Nothing resolves until End Week. The previous desk look is in HudStyle.

const GAP := 10.0
const TOP_H := 68.0
const BOTTOM_H := 78.0
const DRAWER_W := 420.0          ## right column: the lens pane, or the ledger in its place
const WEEK_W := 168.0

var selected_block: Block = null              ## primary block (info panel, single-target orders)
var selected_blocks: Array[Block] = []        ## everything inside the drag square
var hover_block_id: String = ""               ## block highlighted from a list entry
var hover_slot_idx := -1                      ## slot highlighted from a list entry (-1: whole block)

var target_kind := ""                         ## "" or "act": an ActionMenu order is waiting for a map click
var target_action_id := ""                    ## ActionCatalog id being aimed
var target_label := ""
var patrol_path: Array = []                   ## block ids clicked so far for a patrol route
var _options_popup: PopupMenu                 ## sub-choices (donation, bribe tier, racket, take/destroy)
var _pending_order := {}                      ## order waiting on a pop-up choice
var _reach_map := {}                          ## blocks the active crew can reach (vehicles); refreshed when an order is armed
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
var _week_start := {}               ## heat and muscle when this week began (for the trend arrows)

# --- HUD widgets
var desk: TextureRect               ## the baked wood (see _build_desk)
var _desk_bake: SubViewport
var map_frame: Panel
var compass: HudBrass.Compass
var drawer: TabContainer            ## the ledger (Tab); shares the right column with the lens pane
var lens: LensPane                  ## the right column: picked-thing card + Personnel / Businesses / Orders
var cash_label: Label
var net_label: Label
var heat_label: Label
var heat_trend: HudBrass.Trend
var actions_label: Label
var territory_label: Label
var muscle_label: Label
var muscle_trend: HudBrass.Trend
var rivals_box: HBoxContainer
var week_label: Label
var date_label: Label
var btn_details: Button

var action_menu: ActionMenu
var crew_strip: HBoxContainer        ## bottom bar: one chip per crew with its action meter
var personnel: PersonnelScreen       ## P: crews, gear, thugs, recruits
var extort_area: ExtortArea          ## Extort: drag-pick businesses, tick or X
var btn_end_turn: Button
var orders_box: HFlowContainer
var orders_hint: Label

var status_label: Label             ## the map tag: what is under the mouse
var notice_label: Label             ## short-lived messages ("Out of actions")
var _notice_tween: Tween
var summary_panel: PanelContainer   ## "Week 4 in review" telegram after End Week
var summary_label: RichTextLabel
var _summary_tween: Tween

var block_title: Label              ## drawer: Block tab
var block_sub: Label
var block_photo: HudBrass.Photo
var info_label: RichTextLabel
var business_list: VBoxContainer
var results_list: RichTextLabel     ## drawer: Last week tab
var gang_status_label: RichTextLabel ## drawer: Rivals tab


func _ready() -> void:
	add_child(preload("res://autoload/ScreenCapture.gd").new())   ## F12 / Claude screenshots (debug only)
	GameState.reset_new_game()
	EventBus.heat_event.connect(_on_heat_event)
	theme = HudBrass.make_theme()

	_build_desk()
	_build_city()
	_build_top_bar()
	_build_bottom_bar()
	_build_action_menu()
	_build_drawer()
	_build_lens_pane()
	_build_overlays()
	_build_personnel()
	_build_props()
	_mark_week_start()
	_set_drawer_open(false)
	_refresh_all()
	_open_on_home.call_deferred()


# ---------------------------------------------------------------- build

## Start close in over your own front, the way a boss looks at his patch;
## Home still fits the whole city.
func _open_on_home() -> void:
	city_view.fit_city()
	var overview := city_view.zoom
	for block: Block in GameState.grid.blocks.values():
		if block.get_front_owner() == GameState.player_gang_id:
			city_view.look_at_units(city_view.block_centre_units(block), clampf(overview * 2.4, 0.3, 0.8))
			break


func _build_desk() -> void:
	## The wood never changes, so its shader runs once into an off-screen
	## viewport and the desk shows that picture; it re-bakes only on resize
	## (a full-screen procedural shader every frame cost as much as the weather).
	_desk_bake = SubViewport.new()
	_desk_bake.transparent_bg = false
	_desk_bake.render_target_update_mode = SubViewport.UPDATE_ONCE
	var wood := ColorRect.new()
	wood.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/ui/desk_wood.gdshader")
	wood.material = m
	_desk_bake.add_child(wood)
	add_child(_desk_bake)
	desk = TextureRect.new()
	desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desk.stretch_mode = TextureRect.STRETCH_SCALE
	desk.texture = _desk_bake.get_texture()
	desk.resized.connect(func():
		var px := Vector2i(maxi(1, int(desk.size.x)), maxi(1, int(desk.size.y)))
		if px == _desk_bake.size:
			return
		_desk_bake.size = px
		wood.size = Vector2(px)
		m.set_shader_parameter("rect_size", Vector2(px))
		_desk_bake.render_target_update_mode = SubViewport.UPDATE_ONCE)
	add_child(desk)
	map_frame = Panel.new()
	map_frame.add_theme_stylebox_override("panel", HudBrass.frame_box("bezel"))
	map_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(map_frame)


func _build_city() -> void:
	city_view = IsoCityView.new()
	city_view.grid = GameState.grid
	city_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	city_view.mouse_filter = Control.MOUSE_FILTER_STOP
	city_view.gui_input.connect(_on_grid_input)
	city_view.mouse_exited.connect(_clear_mouse_hover)
	city_view.view_moved.connect(func():
		if Rect2(Vector2.ZERO, city_view.size).has_point(city_view.get_local_mouse_position()):
			_update_mouse_hover(city_view.get_local_mouse_position()))
	add_child(city_view)
	compass = HudBrass.Compass.new()
	compass.position = Vector2(14, 14)
	compass.size = Vector2(64, 64)
	city_view.add_child(compass)


## Icon beside a caption over a value, as in a ledger column.
func _stat(icon: String, caption: String, value: Control, extra: Control = null) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(HudBrass.Icon.new(icon, 30))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -2)
	box.add_child(HudBrass.caption(caption))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.add_child(value)
	if extra != null:
		line.add_child(extra)
	box.add_child(line)
	row.add_child(box)
	return row


func _sep() -> VSeparator:
	var s := VSeparator.new()
	var line := StyleBoxLine.new()
	line.color = Color(HudBrass.BRASS, 0.45)
	line.vertical = true
	line.thickness = 1
	line.grow_begin = -6
	line.grow_end = -6
	s.add_theme_stylebox_override("separator", line)
	s.add_theme_constant_override("separation", 26)
	return s


func _build_top_bar() -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = GAP
	bar.offset_right = -GAP
	bar.offset_top = GAP
	bar.offset_bottom = GAP + TOP_H
	bar.add_theme_constant_override("separation", GAP)
	add_child(bar)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", HudBrass.frame_box("leather", 10))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	panel.add_child(row)

	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 10)
	who.add_child(HudBrass.Icon.new("outfit", 38))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -4)
	var name_label := HudBrass.value(22)
	name_label.text = GameState.get_player().display_name.to_upper()
	name_label.add_theme_color_override("font_color", HudBrass.BRASS_HI)
	var home := Label.new()
	home.text = "Bootleg City"
	home.add_theme_font_size_override("font_size", 12)
	home.add_theme_color_override("font_color", HudBrass.CAPTION)
	names.add_child(name_label)
	names.add_child(home)
	who.add_child(names)
	row.add_child(who)
	row.add_child(_sep())

	cash_label = HudBrass.value(21)
	net_label = HudBrass.value(14)
	net_label.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(_stat("cash", "Cash", cash_label, net_label))
	row.add_child(_sep())

	heat_label = HudBrass.value(21)
	heat_trend = HudBrass.Trend.new()
	heat_trend.good_when_up = false
	var heat := _stat("heat", "Police heat", heat_label, heat_trend)
	heat.tooltip_text = "Above %d: arrests thin your hoods. Above %d: raids. At %d: indictment, game over.\nHeat cools a little every week; bribes cool it fast." % [ActionDefs.HEAT_LOW_THRESHOLD, ActionDefs.HEAT_MID_THRESHOLD, ActionDefs.HEAT_HIGH_THRESHOLD]
	row.add_child(heat)
	row.add_child(_sep())

	actions_label = HudBrass.value(21)
	var acts := _stat("actions", "Actions this week", actions_label)
	acts.tooltip_text = "Every order costs one action. Unspent actions are lost at End of Week."
	row.add_child(acts)
	row.add_child(_sep())

	territory_label = HudBrass.value(21)
	var terr := _stat("territory", "Territory", territory_label)
	row.add_child(terr)
	row.add_child(_sep())

	muscle_label = HudBrass.value(21)
	muscle_trend = HudBrass.Trend.new()
	row.add_child(_stat("muscle", "Muscle", muscle_label, muscle_trend))
	row.add_child(_sep())

	rivals_box = HBoxContainer.new()
	rivals_box.add_theme_constant_override("separation", 10)
	row.add_child(_stat("rivals", "Rivals", rivals_box))

	var week_card := PanelContainer.new()
	week_card.custom_minimum_size.x = WEEK_W + 30
	var parch := HudBrass.frame_box("parchment", 8)
	week_card.add_theme_stylebox_override("panel", parch)
	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 6)
	var clock_tex := HudBrass.art("props/pocket-watch.png")
	if clock_tex == null:
		clock_tex = HudBrass.art("clock.png")
	if clock_tex != null:
		var clock := TextureRect.new()
		clock.texture = clock_tex
		clock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		clock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		clock.custom_minimum_size = Vector2(40, 40)
		clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		card_row.add_child(clock)
	var when := VBoxContainer.new()
	when.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	when.alignment = BoxContainer.ALIGNMENT_CENTER
	when.add_theme_constant_override("separation", -2)
	week_label = HudBrass.value(22)
	week_label.add_theme_color_override("font_color", HudBrass.PARCH_INK)
	week_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	date_label = Label.new()
	date_label.add_theme_font_size_override("font_size", 13)
	date_label.add_theme_color_override("font_color", HudBrass.PARCH_MUTED)
	date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	when.add_child(week_label)
	when.add_child(date_label)
	card_row.add_child(when)
	week_card.add_child(card_row)
	bar.add_child(week_card)

	btn_details = _hud_button("Ledger", "Swap the cards for the ledger: block, last week, rivals (Tab)")
	btn_details.toggle_mode = true
	btn_details.custom_minimum_size = Vector2(112, 0)
	btn_details.add_theme_font_size_override("font_size", 18)
	btn_details.toggled.connect(_set_drawer_open)
	bar.add_child(btn_details)


func _hud_button(text: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE     ## keys stay with the game (WASD, 1-6, Enter)
	return b


func _build_bottom_bar() -> void:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = GAP
	row.offset_right = -GAP
	row.offset_top = -GAP - BOTTOM_H
	row.offset_bottom = -GAP
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	_build_crew_strip(row)

	var orders := PanelContainer.new()
	orders.add_theme_stylebox_override("panel", HudBrass.frame_box("leather", 12))
	orders.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.add_child(HudBrass.caption("This week's orders  ·  click one to see its card"))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	orders_box = HFlowContainer.new()
	orders_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orders_box.add_theme_constant_override("h_separation", 6)
	orders_box.add_theme_constant_override("v_separation", 4)
	scroll.add_child(orders_box)
	col.add_child(scroll)
	orders.add_child(col)
	orders_hint = Label.new()
	orders_hint.add_theme_font_override("font", HudStyle.typewriter())
	orders_hint.add_theme_font_size_override("font_size", 14)
	orders_hint.add_theme_color_override("font_color", HudBrass.CREAM)
	row.add_child(orders)

	btn_end_turn = _hud_button("END OF WEEK", "Resolve every order, collect protection, face the police (Enter)")
	btn_end_turn.custom_minimum_size = Vector2(230, BOTTOM_H)
	btn_end_turn.add_theme_font_size_override("font_size", 22)
	btn_end_turn.add_theme_color_override("font_color", HudBrass.BRASS_HI)
	row.add_child(btn_end_turn)
	btn_end_turn.pressed.connect(_on_end_turn_pressed)


## The orders column on the left, between the top and bottom bars.
func _build_action_menu() -> void:
	action_menu = ActionMenu.new()
	action_menu.anchor_bottom = 1.0
	action_menu.offset_left = GAP
	action_menu.offset_right = GAP + ActionMenu.WIDTH
	action_menu.offset_top = GAP + TOP_H + GAP
	action_menu.offset_bottom = -GAP - BOTTOM_H - GAP
	action_menu.problem_of = _action_problem
	action_menu.action_picked.connect(_on_action_picked)
	action_menu.mode_changed.connect(func(_m):
		if target_kind != "":
			_set_status(_hover_text(_hot_block, _hot_slot)))
	add_child(action_menu)
	_options_popup = PopupMenu.new()
	_options_popup.id_pressed.connect(_on_option_chosen)
	## Cleared a frame later: some Godot versions hide the pop-up before they
	## report the chosen item, which would drop the order.
	_options_popup.popup_hide.connect(func(): (func(): _pending_order = {}).call_deferred())
	add_child(_options_popup)


func _build_drawer() -> void:
	drawer = TabContainer.new()
	drawer.anchor_left = 1.0
	drawer.anchor_right = 1.0
	drawer.anchor_bottom = 1.0
	drawer.offset_left = -DRAWER_W - GAP
	drawer.offset_right = -GAP
	drawer.offset_top = GAP + TOP_H + GAP
	drawer.offset_bottom = -GAP - BOTTOM_H - GAP
	drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(drawer)

	# Block: title and district beside a pinned photo, then the businesses.
	var scroll := ScrollContainer.new()
	scroll.name = "Block"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 6)
	scroll.add_child(page)
	var head := HBoxContainer.new()
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	block_title = HudBrass.value(26)
	block_title.add_theme_color_override("font_color", HudBrass.PARCH_INK)
	block_sub = Label.new()
	block_sub.add_theme_font_override("font", HudBrass.serif())
	block_sub.add_theme_font_size_override("font_size", 14)
	block_sub.add_theme_color_override("font_color", HudBrass.PARCH_MUTED)
	block_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(block_title)
	titles.add_child(block_sub)
	head.add_child(titles)
	block_photo = HudBrass.Photo.new()
	head.add_child(block_photo)
	page.add_child(head)
	info_label = _ink_text()
	page.add_child(info_label)
	business_list = VBoxContainer.new()
	business_list.add_theme_constant_override("separation", 0)
	page.add_child(business_list)
	drawer.add_child(scroll)

	var results_page := VBoxContainer.new()
	results_page.name = "Last week"
	var results_tip := Label.new()
	results_tip.text = "Hover an entry to see where it happened."
	results_tip.add_theme_color_override("font_color", HudBrass.PARCH_MUTED)
	results_tip.add_theme_font_size_override("font_size", 13)
	results_page.add_child(results_tip)
	results_list = _ink_text(true)
	results_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	results_list.scroll_active = true
	results_list.fit_content = false
	results_list.add_theme_font_override("normal_font", HudStyle.typewriter())
	results_list.add_theme_font_size_override("normal_font_size", 14)
	results_list.add_theme_constant_override("line_separation", 6)
	results_list.meta_underlined = false
	results_list.meta_hover_started.connect(func(meta):
		hover_block_id = str(meta)
		hover_slot_idx = -1
		_refresh_grid_colors())
	results_list.meta_hover_ended.connect(func(_meta): _clear_hover())
	results_page.add_child(results_list)
	drawer.add_child(results_page)

	var rivals := ScrollContainer.new()
	rivals.name = "Rivals"
	rivals.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gang_status_label = _ink_text()
	rivals.add_child(gang_status_label)
	drawer.add_child(rivals)


## The right column's cards (scripts/ui/lens_pane.gd).
func _build_lens_pane() -> void:
	lens = LensPane.new()
	lens.anchor_left = 1.0
	lens.anchor_right = 1.0
	lens.anchor_bottom = 1.0
	lens.offset_left = -DRAWER_W - GAP - LensPane.TAB_W   ## its folder tabs stand in the gap by the map
	lens.offset_right = -GAP
	lens.offset_top = GAP + TOP_H + GAP
	lens.offset_bottom = -GAP - BOTTOM_H - GAP
	lens.city_view = city_view
	lens.order_text = _act_or_order_text
	add_child(lens)
	lens.zoom_to.connect(_zoom_to_lot)
	lens.order_on.connect(_order_from_card)
	lens.cancel_order.connect(func(i):
		if lens.context.get("kind", "") == "order":
			lens.context = {}
		_on_order_activated(i))
	lens.hover_lot.connect(func(bid, slot):
		if bid == "":
			_clear_hover()
		else:
			hover_block_id = bid
			hover_slot_idx = slot
			_refresh_grid_colors())
	lens.changed.connect(_refresh_all)
	lens.notice.connect(_notice)
	lens.open_personnel.connect(func(page):
		_end_extort()
		_exit_target_mode()
		personnel.open(page)
		_refresh_all())


func _act_or_order_text(o: Dictionary) -> String:
	return _act_text(o) if o.get("type", "") == "act" else _order_text(o)


## Bring a lot into view (and light it) without moving further out than we are.
func _zoom_to_lot(block: Block, slot: int) -> void:
	if block == null:
		return
	slot = clampi(slot, 0, block.businesses.size() - 1)
	city_view.look_at_units(city_view.lot_centre_units(block, slot), maxf(city_view.zoom, 0.7))
	_show_lot(block, slot)


## Light a lot on the map the way a click does; its card goes in the lens pane,
## not over the map.
func _show_lot(block: Block, slot: int) -> void:
	city_view.inspect(block, slot, "")
	city_view._card.visible = false    ## IsoCityView's floating card: the lens pane shows it now


## A card's action button (Upgrade, Fortify, New order...): aim the order at
## that lot at once, the same way a map click would.
func _order_from_card(id: String, block: Block, slot: int, at: Vector2) -> void:
	_exit_target_mode()
	var why := _action_problem(id)
	if why != "":
		_on_turn_log(why)
		return
	var me := GameState.get_player()
	target_action_id = id
	_reach_map = CrewSystem.reachable_blocks(me, me.active_crew()) if me.has_crews() else {}
	_aim_at(block, slot, at)
	target_action_id = ""
	_refresh_grid_colors()


func _ink_text(plain := false) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("default_color", HudBrass.PARCH_INK)
	if not plain:
		label.add_theme_font_override("normal_font", HudBrass.serif())
		label.add_theme_font_override("bold_font", HudBrass.serif(true))
	return label


func _build_overlays() -> void:
	## The map tag (bottom-left of the map), notices and the week telegram.
	status_label = Label.new()
	status_label.add_theme_font_override("font", HudBrass.serif(true))
	status_label.add_theme_font_size_override("font_size", 14)
	status_label.add_theme_color_override("font_color", HudBrass.PARCH_INK)
	var tag := HudBrass.frame_box("parchment", 6)
	tag.content_margin_left = 12
	tag.content_margin_right = 12
	status_label.add_theme_stylebox_override("normal", tag)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_label.anchor_top = 1.0
	status_label.anchor_bottom = 1.0
	status_label.offset_left = 14
	status_label.offset_top = -50
	status_label.offset_bottom = -14
	city_view.add_child(status_label)

	notice_label = Label.new()
	notice_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	notice_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	notice_label.offset_top = -64
	notice_label.offset_bottom = -18
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice_label.add_theme_font_override("font", HudBrass.serif(true))
	notice_label.add_theme_font_size_override("font_size", 16)
	notice_label.add_theme_color_override("font_color", HudBrass.CREAM)
	var nbg := HudBrass.frame_box("leather", 10)
	nbg.content_margin_left = 22
	nbg.content_margin_right = 22
	notice_label.add_theme_stylebox_override("normal", nbg)
	notice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_label.modulate.a = 0.0
	city_view.add_child(notice_label)

	summary_panel = PanelContainer.new()
	var sbg := HudBrass.frame_box("parchment", 18)
	sbg.content_margin_left = 30
	sbg.content_margin_right = 30
	summary_panel.add_theme_stylebox_override("panel", sbg)
	summary_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	summary_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	summary_panel.offset_top = 18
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
	summary_label.add_theme_color_override("default_color", HudBrass.PARCH_INK)
	summary_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary_panel.add_child(summary_label)
	summary_panel.visible = false
	city_view.add_child(summary_panel)


## Desk dressing from the props sheet: an ashtray and a pen lying on the
## ledger's bottom corner, and a wax seal on the week's telegram. Purely
## decorative; they never take the mouse.
var _props: Array[Control] = []

func _prop(path: String, w: float, rot := 0.0) -> TextureRect:
	var tex := HudBrass.art(path)
	if tex == null:
		return null
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(w, w * tex.get_size().y / tex.get_size().x)
	r.pivot_offset = r.size * 0.5
	r.rotation = rot
	return r


func _build_props() -> void:
	var ash := _prop("props/ashtray.png", 150, 0.05)
	if ash != null:
		add_child(ash)
		_props.append(ash)
	var pen := _prop("props/pen.png", 230, -0.12)
	if pen != null:
		add_child(pen)
		_props.append(pen)
	var seal := _prop("props/wax-seal.png", 56, 0.2)
	if seal != null:
		summary_label.add_child(seal)   ## a label lays out no children, so it stays where put
		summary_label.resized.connect(func(): seal.position = summary_label.size - Vector2(20, 30))
	get_viewport().size_changed.connect(_place_props)
	_place_props()


func _place_props() -> void:
	var vp := get_viewport_rect().size
	if _props.size() > 0:
		var ash := _props[0]
		ash.position = Vector2(vp.x - ash.size.x + 14, vp.y - BOTTOM_H - GAP - ash.size.y + 8)
	if _props.size() > 1:
		var pen := _props[1]
		pen.position = Vector2(vp.x - DRAWER_W - GAP + 16, vp.y - BOTTOM_H - GAP - 54)
		pen.visible = drawer.visible    ## the pen lies across the ledger, not the cards


func _set_drawer_open(open: bool) -> void:
	drawer.visible = open
	if lens != null:
		lens.visible = not open
	for p in _props:
		p.visible = open
	btn_details.set_pressed_no_signal(open)
	## The map takes the desk between the bars and (when open) the ledger;
	## the city sits inside the bezel.
	map_frame.offset_left = GAP + ActionMenu.WIDTH + GAP
	map_frame.offset_top = GAP + TOP_H + GAP
	map_frame.offset_right = -GAP - DRAWER_W - LensPane.TAB_W - 2.0     ## the right column is always there: cards or ledger
	map_frame.offset_bottom = -GAP - BOTTOM_H - GAP
	var b := HudBrass.bezel_inset()
	city_view.offset_left = map_frame.offset_left + b
	city_view.offset_top = map_frame.offset_top + b
	city_view.offset_right = map_frame.offset_right - b
	city_view.offset_bottom = map_frame.offset_bottom - b
	city_view.redraw_all()


# ---------------------------------------------------------------- refresh

func _refresh_all() -> void:
	if lens != null:
		lens.refresh()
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


func _mark_week_start() -> void:
	var me := GameState.get_player()
	_week_start = {"heat": me.heat, "muscle": me.total_strength}


func _refresh_top_bar() -> void:
	var me := GameState.get_player()
	var flow := TurnManager.income_breakdown(me.gang_id)
	cash_label.text = HudStyle.money(me.cash)
	net_label.text = HudStyle.signed_money(flow["net"])
	net_label.add_theme_color_override("font_color", HudBrass.UP if flow["net"] >= 0 else HudBrass.DOWN)
	cash_label.get_parent().get_parent().get_parent().tooltip_text = "Each week:\n  Fronts (legal)       %s\n  Protection (illegal) %s\n  Upkeep              -%s\n  Net                  %s" % [
			HudStyle.money(flow["legal"]), HudStyle.money(flow["illegal"]), HudStyle.money(flow["upkeep"]), HudStyle.signed_money(flow["net"])]

	heat_label.text = "%d" % int(round(me.heat))
	var heat_col := HudBrass.CREAM
	if me.heat >= ActionDefs.HEAT_MID_THRESHOLD:
		heat_col = HudBrass.DOWN
	elif me.heat >= ActionDefs.HEAT_LOW_THRESHOLD:
		heat_col = Color(0.95, 0.7, 0.3)
	heat_label.add_theme_color_override("font_color", heat_col)
	heat_trend.set_dir(signi(int(round(me.heat - _week_start.get("heat", me.heat)))))
	actions_label.text = "%d / %d" % [me.actions_remaining(), me.max_actions()]
	var held := _held_counts(me.gang_id)
	territory_label.text = "%d Block%s" % [held["blocks"], "" if held["blocks"] == 1 else "s"]
	territory_label.get_parent().get_parent().get_parent().tooltip_text = "%d blocks fully controlled, %d businesses paying you or fronting for you.\nYou can only move into blocks next to ones you fully control." % [held["blocks"], held["businesses"]]
	muscle_label.text = "%d" % me.total_strength
	muscle_trend.set_dir(signi(me.total_strength - int(_week_start.get("muscle", me.total_strength))))
	week_label.text = "Week %d" % (GameState.current_turn + 1)
	date_label.text = "Mon, " + HudStyle.date_for_turn(GameState.current_turn)

	for c in rivals_box.get_children():
		c.queue_free()
	for gang_id in GameState.gangs:
		var g: GangData = GameState.gangs[gang_id]
		if g.is_player:
			continue
		var their := _held_counts(gang_id)
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 4)
		var dot := ColorRect.new()
		dot.color = IsoCityView.gang_color(gang_id)
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := HudBrass.value(18)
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
	action_menu.refresh()
	_refresh_crew_strip()
	if personnel != null:
		personnel.refresh()


## Why an action in the menu can't be used right now ("" when it can).
func _action_problem(id: String) -> String:
	var me := GameState.get_player()
	if me.actions_remaining() <= 0:
		return "Out of actions this week."
	if id == "extort" and me.has_crews() and me.active_crew().actions_left <= 0:
		return "%s has no actions left this week." % me.active_crew().display_name()
	var free_cash := me.cash - ActionSystem.pending_cash(TurnManager.pending_orders, me)
	if id == "donate" and free_cash < 200:
		return "Not enough cash (donations start at $200)."
	if id == "open_racket" and free_cash < 250:
		return "Not enough cash (rackets start at $250)."
	return ""


## Can this lot be clicked for the armed order? (also paints valid targets)
func _slot_valid(block: Block, slot: int) -> bool:
	var me := GameState.get_player()
	match ActionCatalog.get_def(target_action_id).get("target", ""):
		"business":
			return ActionSystem.business_problem(target_action_id, block, slot, me, _reach_map, _buying(block, slot)) == ""
		"block":
			return ActionSystem.block_problem(target_action_id, block, me) == ""
		"path":
			return patrol_path.has(block.block_id) or ActionSystem.path_problem(patrol_path, block, me) == ""
	return false


## Is a Buy business order already queued for this lot? (a racket can follow it)
func _buying(block: Block, slot: int) -> bool:
	if target_action_id != "open_racket" or block == null:
		return false
	for o in TurnManager.pending_orders:
		if o.get("action", "") == "open_business" and o.get("block_id", "") == block.block_id and o.get("slot", -1) == slot:
			return true
	return false


func _target_problem(block: Block, slot: int) -> String:
	var me := GameState.get_player()
	match ActionCatalog.get_def(target_action_id).get("target", ""):
		"business":
			return ActionSystem.business_problem(target_action_id, block, slot, me, _reach_map, _buying(block, slot))
		"block":
			return ActionSystem.block_problem(target_action_id, block, me)
		"path":
			if not patrol_path.is_empty() and block != null and patrol_path[patrol_path.size() - 1] == block.block_id:
				return ""
			return ActionSystem.path_problem(patrol_path, block, me)
	return "?"


func _refresh_grid_colors() -> void:
	var me := GameState.player_gang_id
	var marked := {}      ## block_id -> Array[int] of slots with queued orders
	var block_orders := {}
	for o in TurnManager.pending_orders:
		var bid: String = o.get("block_id", "")
		for pb in o.get("path", []):
			block_orders[pb] = true
		if bid == "":
			continue
		for t in o.get("targets", []):
			if not marked.has(t["block_id"]):
				marked[t["block_id"]] = [] as Array[int]
			marked[t["block_id"]].append(t["slot"])
		if o.has("targets"):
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
	## Business orders dim everything but valid lots; block orders just outline
	## the block under the mouse (and the patrol route so far).
	var lot_aim: bool = target_kind != "" and ActionCatalog.get_def(target_action_id).get("target", "") == "business"
	city_view.target_mode = lot_aim or _extorting()
	city_view.block_aim = target_kind != "" and not lot_aim
	city_view.valid_slots.clear()
	if _extorting():
		## Out of actions: only what's painted stays lit, the rest goes dim.
		if not extort_area.is_full():
			for bid in extort_area.valid:
				city_view.valid_slots[bid] = extort_area.valid[bid]
		else:
			for t in extort_area.picks:
				if not city_view.valid_slots.has(t["block_id"]):
					city_view.valid_slots[t["block_id"]] = [] as Array[int]
				city_view.valid_slots[t["block_id"]].append(t["slot"])
		for t in extort_area.picks:
			if not marked.has(t["block_id"]):
				marked[t["block_id"]] = [] as Array[int]
			marked[t["block_id"]].append(t["slot"])
	if lot_aim:
		for block: Block in GameState.grid.blocks.values():
			var valid: Array[int] = []
			for i in range(block.businesses.size()):
				if _slot_valid(block, i):
					valid.append(i)
			city_view.valid_slots[block.block_id] = valid
	for bid in patrol_path:
		block_orders[bid] = true
	city_view.marked_slots = marked
	city_view.marked_blocks = block_orders
	city_view.redraw_all()


func _refresh_info_panel() -> void:
	for c in business_list.get_children():
		c.queue_free()
	if selected_block == null:
		block_title.text = "No block chosen"
		block_sub.text = "Click a block on the map"
		block_photo.visible = false
		info_label.text = "Drag across several blocks to pick them all. Ctrl adds to the choice, right-drag takes blocks away.\n\n[color=#6b5238]Wheel zooms, middle-drag or WASD pans, Home fits the city, M changes the weather, Tab closes the ledger.[/color]"
		return

	var me := GameState.player_gang_id
	block_title.text = "Block %s" % selected_block.block_id.replace(",", "-")
	var sub := ""
	var population = GameState.get("population")
	if population != null and population.has_method("district_of"):
		var hood: String = population.district_of(selected_block.block_id)
		if hood != "":
			sub = PopulationDefs.district_name(hood)
	if selected_blocks.size() > 1:
		sub += ("  ·  " if sub != "" else "") + "+%d more blocks" % (selected_blocks.size() - 1)
	block_sub.text = sub
	block_photo.visible = true
	block_photo.tilt = 0.05 if hash(selected_block.block_id) % 2 == 0 else -0.04
	var photo_tex: Texture2D = null
	for b in selected_block.businesses:
		if b.econ_type != Business.EconType.RESIDENCE and b.status != Business.Status.DESTROYED:
			photo_tex = city_view.building_texture(b)
			if photo_tex != null:
				break
	if photo_tex == null and not selected_block.businesses.is_empty():
		photo_tex = city_view.building_texture(selected_block.businesses[0])
	block_photo.set_texture(photo_tex)

	var held := 0
	for b in selected_block.businesses:
		if b.is_controlled_by(me):
			held += 1
	var text := "You hold [b]%d of %d[/b]  –  " % [held, selected_block.businesses.size()]
	if TerritorySystem.is_fully_controlled(selected_block, me):
		text += "[color=#21692a]yours[/color]\n"
	elif TerritorySystem.can_operate_in(selected_block, GameState.get_player(), GameState.grid):
		text += "[color=#21692a]open to you[/color]\n"
	else:
		text += "[color=#b01e12]locked[/color]\n[i][color=#6b5238]Take a neighbouring block completely to unlock this area.[/color][/i]\n"
	text += "Hostility to you:  %d%%" % int(round(TerritorySystem.hostility_for(selected_block, GameState.get_player(), GameState.grid) * 100.0))
	var feel: Array[String] = []
	var fear: float = selected_block.fear.get(me, 0.0)
	var goodwill: float = selected_block.goodwill.get(me, 0.0)
	if fear >= 0.05:
		feel.append("fear %d%%" % int(round(fear * 100)))
	if goodwill >= 0.05:
		feel.append("goodwill %d%%" % int(round(goodwill * 100)))
	var guard := ActionSystem.guard_for(selected_block, me)
	if guard > 0.0:
		feel.append("guarded %d%%" % int(round(guard * 100)))
	match GameState.get_player().bribe_tiers.get(selected_block.block_id, 0):
		1: feel.append("cops look away")
		2: feel.append("dirty cops")
	if not feel.is_empty():
		text += "\n[color=#6b5238]" + "  ·  ".join(feel) + "[/color]"
	info_label.text = text

	business_list.add_child(_rule())
	for i in range(selected_block.businesses.size()):
		var b: Business = selected_block.businesses[i]
		var col := "#%s" % IsoCityView.gang_color(b.owner_gang_id).darkened(0.45).to_html(false)
		var state := ""
		match b.status:
			Business.Status.NEUTRAL: state = "independent"
			Business.Status.PAYING: state = "[color=%s]pays %s[/color]" % [col, _gang_short(b.owner_gang_id)]
			Business.Status.FRONT: state = "[color=%s]front for %s[/color]  ·  garrison %d" % [col, _gang_short(b.owner_gang_id), b.garrison_strength]
			Business.Status.RESISTING: state = "[color=#a0520f]holding out[/color]  ·  resists %d%%" % int(round(b.resistance * 100.0))
			Business.Status.DESTROYED: state = "[color=#b01e12]destroyed[/color]"
		if b.racket_id != "" and (b.owner_gang_id == me or b.is_scouted_by(me, GameState.current_turn)):
			state += "  ·  [color=#7a1f6b]%s[/color]" % RacketDefs.racket_name(b.racket_id).to_lower()
		elif b.is_scouted_by(me, GameState.current_turn) and b.owner_gang_id != me:
			state += "  ·  scouted"
		var line := _ink_text()
		line.text = "[b]%s[/b] – %s\n[font_size=13][color=#5e4830]Earns %s a week  ·  pays %s[/color][/font_size]" % [BusinessDefs.display_name(b.econ_type), state, HudStyle.money(b.gross_income), HudStyle.money(b.base_protection_revenue)]
		var slot := i
		var bid := selected_block.block_id
		line.mouse_filter = Control.MOUSE_FILTER_PASS
		line.mouse_entered.connect(func():
			hover_block_id = bid
			hover_slot_idx = slot
			_refresh_grid_colors())
		line.mouse_exited.connect(_clear_hover)
		business_list.add_child(line)
		business_list.add_child(_rule())
	var foot := _ink_text()
	foot.text = "[i][color=#6b5238]Centre: empty lot (racket site)[/color][/i]"
	business_list.add_child(foot)


func _rule() -> HSeparator:
	var sep := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = Color(HudBrass.PARCH_MUTED, 0.45)
	line.thickness = 1
	sep.add_theme_stylebox_override("separator", line)
	sep.add_theme_constant_override("separation", 8)
	return sep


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
		var col := "#%s" % IsoCityView.gang_color(gang_id).darkened(0.45).to_html(false)
		var dead: bool = g.is_eliminated and not g.is_player
		text += "[color=%s][b]%s[/b][/color]%s\n" % [col, g.display_name, "  [color=#6b5238](wiped out)[/color]" if dead else ""]
		text += "Cash %s  (%s a week)\n" % [HudStyle.money(g.cash), HudStyle.signed_money(flow["net"])]
		text += "[color=#6b5238]%d businesses  ·  %d blocks  ·  muscle %d  ·  heat %d[/color]\n\n" % [held["businesses"], held["blocks"], g.total_strength, int(round(g.heat))]
	gang_status_label.text = text


func _order_text(o: Dictionary) -> String:
	match o["type"]:
		"extort":
			if o.has("targets"):
				return "%s: extort %d businesses (%d action%s)" % [_crew_name(o), o["targets"].size(), o.get("cost", 1), "" if o.get("cost", 1) == 1 else "s"]
			return "Extort every non-paying business at %s" % o["block_id"]
		"siege": return "Attack %s at %s" % [o.get("label", "front"), o["block_id"]]
		"soften": return "%s %s at %s" % [ActionDefs.action_name(o["action"]), o.get("label", "business"), o["block_id"]]
		"bribe": return "Bribe the police"
		"act": return _act_text(o)
	return "?"


## Full wording of an ActionMenu order (chip tooltip).
func _act_text(o: Dictionary) -> String:
	var id: String = o.get("action", "")
	var t := ActionCatalog.action_name(id)
	var opt: String = o.get("option", "")
	match id:
		"donate": t += " to a %s" % ActionCatalog.DONATIONS.get(opt, {}).get("name", "?").to_lower()
		"bribe": t += ": %s" % ActionCatalog.BRIBES.get(opt, {}).get("name", "?").to_lower()
		"open_racket": t += ": %s" % RacketDefs.racket_name(opt).to_lower()
		"attack": t += " and %s" % ("take over" if opt == "take" else "destroy")
	if o.has("path"):
		t += " route " + " > ".join(o["path"])
	elif o.has("label"):
		t += " the %s at %s" % [o["label"], o["block_id"]]
	else:
		t += " at %s" % o.get("block_id", "")
	if ActionCatalog.uses_mode(id):
		t += "  (%s)" % ("quiet, at night" if o.get("mode", "loud") == "quiet" else "loud, by day")
	var cost := ActionSystem.order_cost(o, GameState.get_player())
	if cost > 0:
		t += "\nCosts %s" % HudStyle.money(cost)
	return t


func _order_chip_text(o: Dictionary) -> String:
	match o["type"]:
		"extort":
			if o.has("targets"):
				return "Extort ×%d" % o["targets"].size()
			return "Extort %s" % o["block_id"]
		"siege": return "Attack %s" % o["block_id"]
		"soften": return "%s %s" % [ActionDefs.action_name(o["action"]).split("/")[0], o["block_id"]]
		"bribe": return "Bribe"
		"act":
			var night := "☾ " if ActionCatalog.uses_mode(o.get("action", "")) and o.get("mode", "") == "quiet" else ""
			return "%s%s %s" % [night, ActionCatalog.action_name(o.get("action", "")), o.get("block_id", "")]
	return "?"


func _refresh_orders_list() -> void:
	for c in orders_box.get_children():
		orders_box.remove_child(c)
		if c != orders_hint:
			c.queue_free()
	if TurnManager.pending_orders.is_empty():
		orders_hint.text = "No orders yet. Pick one from the Orders column on the left."
		orders_box.add_child(orders_hint)
		return
	for i in TurnManager.pending_orders.size():
		var o: Dictionary = TurnManager.pending_orders[i]
		var chip := _hud_button(_order_chip_text(o), _act_or_order_text(o) + "\nClick to see its card (cancel it there).")
		chip.add_theme_font_override("font", HudStyle.typewriter(true))
		chip.add_theme_font_size_override("font_size", 13)
		chip.add_theme_stylebox_override("normal", HudStyle.card_box(HudBrass.PARCH, HudBrass.PARCH_MUTED, 1, 2))
		chip.add_theme_stylebox_override("hover", HudStyle.card_box(HudBrass.PARCH.lightened(0.15), HudBrass.BRASS, 1, 3))
		chip.add_theme_stylebox_override("pressed", HudStyle.card_box(HudBrass.PARCH, HudBrass.LOCKED, 1, 1))
		chip.add_theme_color_override("font_color", HudBrass.PARCH_INK)
		chip.add_theme_color_override("font_hover_color", HudBrass.LOCKED)
		var idx := i
		chip.pressed.connect(func():
			_set_drawer_open(false)
			lens.open_lens("orders", "This week")
			lens.show_order(idx))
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
		results_list.text = "[color=#6b5238]Nothing yet: end your first week.[/color]"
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
		return prefix + (_aim_hint() if target_kind != "" else "")
	var block_aim: bool = target_kind != "" and ActionCatalog.get_def(target_action_id).get("target", "") in ["block", "path"]
	if slot < 0 or block_aim:
		var bt := "%sBlock %s" % [prefix, block.block_id]
		if block_aim:
			var why := _target_problem(block, 0)
			bt += ("  [%s]" % why) if why != "" else ("  " + _aim_hint())
		return bt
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
		var why := _target_problem(block, slot)
		text = prefix + text + (("  [%s]" % why) if why != "" else "")
	return text


func _aim_hint() -> String:
	match ActionCatalog.get_def(target_action_id).get("target", ""):
		"block": return "click a block. Right-click or Esc cancels."
		"path":
			if patrol_path.is_empty():
				return "click the first block of the route. Right-click or Esc cancels."
			return "route %d/%d: click the next block, Enter (or the last block again) to confirm." % [patrol_path.size(), ActionCatalog.PATROL_MAX]
	return "click a business. Right-click or Esc cancels."


# ---------------------------------------------------------------- building card

## A click (not a drag) on a building opens its card; a click on a street or
## yard closes it.
func _inspect_at(pos: Vector2) -> void:
	var hit := city_view.pick(pos)
	var block: Block = hit["block"]
	var slot: int = hit["slot"]
	if block == null or slot < 0:
		city_view.close_card()
		if lens.context.get("kind", "") in ["business", "racket"]:
			lens.clear_context()
		return
	_show_lot(block, slot)
	lens.show_business(block, slot)
	if drawer.visible:
		_set_drawer_open(false)


## The picked lot stays lit on the map; its details live on the lens card.
func _refresh_card() -> void:
	if city_view != null and city_view.inspect_block != null:
		_show_lot(city_view.inspect_block, city_view.inspect_slot)


## What the actions overhaul adds to a building card: rackets (yours, or a
## rival's you've scouted), damage, and your scouting report.
func _intel_text(block: Block, b: Business) -> String:
	var me := GameState.get_player()
	var t := ""
	var scouted := b.is_scouted_by(me.gang_id, GameState.current_turn)
	if b.racket_id != "" and (b.owner_gang_id == me.gang_id or scouted):
		t += "Racket: [b]%s[/b], about $%d a week\n" % [RacketDefs.racket_name(b.racket_id), RacketDefs.weekly_income(b, block, GameState.grid)]
	if b.damaged_until >= GameState.current_turn:
		t += "[color=#b8601a]Trashed: takings halved until week %d[/color]\n" % (b.damaged_until + 1)
	if b.status == Business.Status.DESTROYED and b.soft_respawn:
		t += "[color=#9aa]The next tenant will scare easily.[/color]\n"
	if scouted and b.owner_gang_id != me.gang_id:
		t += "\n[i]Scouting report (fresh until week %d):[/i] %s\n" % [b.scouted_until[me.gang_id] + 1, ActionSystem.scout_report(b, me)]
	return t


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
	t += _intel_text(block, b)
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
	if _extorting():
		if not extort_area.handle_input(event) and event is InputEventMouseMotion:
			_update_mouse_hover(event.position)
		return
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
			_aim_at(block, hit["slot"], event.global_position)


## A map click while an order is armed.
func _aim_at(block: Block, slot: int, screen_pos: Vector2) -> void:
	var me := GameState.get_player()
	var def := ActionCatalog.get_def(target_action_id)
	var kind: String = def.get("target", "")
	if kind == "block" or kind == "path":
		slot = 0
	var why := _target_problem(block, slot)
	if why != "":
		_on_turn_log(why)
		return
	if kind == "path":
		if not patrol_path.is_empty() and patrol_path[patrol_path.size() - 1] == block.block_id:
			_confirm_patrol()
			return
		patrol_path.append(block.block_id)
		_set_status(_hover_text(block, slot))
		_refresh_grid_colors()
		if patrol_path.size() >= ActionCatalog.PATROL_MAX:
			_confirm_patrol()
		return
	var order := {"type": "act", "action": target_action_id, "block_id": block.block_id, "crew_id": "",
		"mode": action_menu.mode if ActionCatalog.uses_mode(target_action_id) else "loud"}
	if kind == "business":
		order["slot"] = slot
		order["label"] = BusinessDefs.display_name(block.businesses[slot].econ_type).to_lower()
		if target_action_id == "open_business":
			order["price"] = ActionSystem.open_business_price(block, block.businesses[slot], me)
		elif target_action_id == "upgrade":
			order["price"] = ActionSystem.upgrade_price(block.businesses[slot])
	var options := ActionSystem.options_for(target_action_id, block, slot, me)
	if options.is_empty():
		_queue(order)
		return
	_pending_order = order
	_options_popup.clear()
	var free_cash := me.cash - ActionSystem.pending_cash(TurnManager.pending_orders, me)
	for i in options.size():
		var opt: Dictionary = options[i]
		_options_popup.add_item(opt["label"], i)
		_options_popup.set_item_metadata(i, opt["id"])
		_options_popup.set_item_disabled(i, opt["disabled"] or opt["cost"] > free_cash)
		_options_popup.set_item_tooltip(i, opt["tip"] + ("\nNot enough cash." if opt["cost"] > free_cash else ""))
	_options_popup.position = Vector2i(screen_pos) + Vector2i(8, 8)
	_options_popup.reset_size()
	_options_popup.popup()


func _on_option_chosen(id: int) -> void:
	if _pending_order.is_empty():
		return
	var order := _pending_order.duplicate()
	order["option"] = _options_popup.get_item_metadata(_options_popup.get_item_index(id))
	_pending_order = {}
	_queue(order)


func _confirm_patrol() -> void:
	if patrol_path.is_empty():
		return
	var order := {"type": "act", "action": "patrol", "block_id": patrol_path[0], "path": patrol_path.duplicate(), "crew_id": "", "mode": action_menu.mode}
	patrol_path.clear()
	_queue(order)


## Queue an ActionMenu order if there's an action and the cash for it.
## The order stays armed so you can aim the same order again.
func _queue(order: Dictionary) -> void:
	var me := GameState.get_player()
	var cost := ActionSystem.order_cost(order, me)
	if cost > 0 and me.cash - ActionSystem.pending_cash(TurnManager.pending_orders, me) < cost:
		_on_turn_log("Not enough cash for that this week.")
		return
	if not TurnManager.queue_order(order):
		_on_turn_log("Out of actions this week.")
		_exit_target_mode()
		_refresh_all()
		return
	_on_turn_log("Queued: " + _act_text(order).split("\n")[0])
	_refresh_all()
	if target_kind != "":
		_set_status(_hover_text(_hot_block, _hot_slot))


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_P:
		_toggle_personnel()
		get_viewport().set_input_as_handled()
		return
	if personnel.visible and event.keycode == KEY_ESCAPE:
		_toggle_personnel()
		get_viewport().set_input_as_handled()
		return
	if _extorting():
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_confirm_extort()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE:
			_end_extort()
			get_viewport().set_input_as_handled()
			return
	if action_menu.handle_key(event.keycode):
		get_viewport().set_input_as_handled()
		return
	if (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and not patrol_path.is_empty():
		_confirm_patrol()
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
		if city_view.inspect_block != null or not lens.context.is_empty():
			city_view.close_card()
			lens.clear_context()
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
	## Extort mode: drag a box over the map to pick businesses, then tick to
	## queue one order for the active crew (one action per
	## CrewDefs.EXTORT_PER_ACTION businesses) or X to drop it. Blocks already
	## selected start picked. Pressing Extort again backs out.
	if _extorting():
		_end_extort()
		return
	_exit_target_mode()
	var me := GameState.get_player()
	var crew := me.active_crew()
	var reach := CrewSystem.reachable_blocks(me, crew) if crew != null else {}
	var queued := {}
	for o in TurnManager.pending_orders:
		for t in o.get("targets", []):
			queued["%s|%d" % [t["block_id"], t["slot"]]] = true
	var valid := {}
	for block: Block in GameState.grid.blocks.values():
		var slots: Array[int] = []
		for i in block.businesses.size():
			if TurnManager.extort_valid(block, i, me.gang_id, reach) and not queued.has("%s|%d" % [block.block_id, i]):
				slots.append(i)
		if not slots.is_empty():
			valid[block.block_id] = slots
	if valid.is_empty():
		_on_turn_log("Nothing within reach to extort. Take a block completely, or get the crew a car.")
		return
	## Nothing starts picked: you paint what you want (up to what the crew can manage).
	var room: int = (crew.actions_left if crew != null else me.actions_remaining()) * CrewDefs.EXTORT_PER_ACTION
	extort_area.begin(valid, [], room)
	action_menu.set_active("extort")
	city_view.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_on_turn_log("Extort: paint over the businesses to lean on (right-click de-paints), then tick.")
	_refresh_grid_colors()


func _extorting() -> bool:
	return extort_area != null and extort_area.visible


func _extort_summary() -> void:
	var me := GameState.get_player()
	var crew := me.active_crew()
	var n := extort_area.picks.size()
	var cost := TurnManager.extort_cost(n)
	var left := crew.actions_left if crew != null else me.actions_remaining()
	var who := crew.display_name() if crew != null else "You"
	var text := "%s  ·  extort %d business%s  ·  %d of %d action%s" % [who, n, "" if n == 1 else "es", cost, left, "" if left == 1 else "s"]
	if n == 0:
		text = "%s  ·  paint over businesses to pick them" % who
	elif cost > left:
		text += "  ·  too many for this crew"
	elif extort_area.is_full():
		text += "  ·  no actions left for more"
	extort_area.set_summary(text, n > 0 and cost <= left)
	_refresh_grid_colors()


func _confirm_extort() -> void:
	var picks: Array = extort_area.picks.duplicate()
	if picks.is_empty():
		return
	var cost := TurnManager.extort_cost(picks.size())
	var order := {"type": "extort", "targets": picks, "block_id": picks[0]["block_id"], "cost": cost, "crew_id": ""}
	if not TurnManager.queue_order(order):
		_on_turn_log("Not enough actions: that needs %d." % cost)
		return
	_on_turn_log("Queued: " + _order_text(order))
	_end_extort()
	_refresh_all()


func _end_extort() -> void:
	if extort_area == null or not extort_area.visible:
		return
	extort_area.end()
	action_menu.set_active("")
	city_view.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_refresh_grid_colors()


func _crew_name(o: Dictionary) -> String:
	var c := TurnManager.order_crew(GameState.get_player(), o)
	return c.display_name() if c != null else "Your men"


# ---------------------------------------------------------------- crews

## Bottom bar, left: one chip per crew (name and a meter of the actions it
## has left); clicking one makes it the crew new orders go to. Then the
## Personnel button (P).
func _build_crew_strip(row: HBoxContainer) -> void:
	crew_strip = HBoxContainer.new()
	crew_strip.add_theme_constant_override("separation", 6)
	row.add_child(crew_strip)
	var btn := _hud_button("PERSONNEL", "Crews, captains, weapons, vehicles, thugs and recruits (P)")
	btn.custom_minimum_size = Vector2(150, BOTTOM_H)
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", HudBrass.BRASS_HI)
	btn.pressed.connect(_toggle_personnel)
	row.add_child(btn)


func _refresh_crew_strip() -> void:
	if crew_strip == null:
		return
	for c in crew_strip.get_children():
		crew_strip.remove_child(c)
		c.queue_free()
	var me := GameState.get_player()
	for i in me.crews.size():
		var crew: Crew = me.crews[i]
		var active := i == me.active_crew_idx
		var b := _hud_button("", "%s: %d of %d actions left this week, strength %d.\nClick to give new orders to this crew." % [
			crew.display_name(), crew.actions_left, CrewSystem.max_actions(crew), int(round(CrewSystem.strength(crew)))])
		b.toggle_mode = true
		b.set_pressed_no_signal(active)
		b.custom_minimum_size = Vector2(170, BOTTOM_H)
		var col := VBoxContainer.new()
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.offset_left = 14
		col.offset_right = -12
		col.offset_top = 10
		col.offset_bottom = -10
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 4)
		var name_l := HudBrass.value(16)
		name_l.text = crew.display_name()
		name_l.clip_text = true
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if active:
			name_l.add_theme_color_override("font_color", HudBrass.BRASS_HI)
		col.add_child(name_l)
		var meter_row := HBoxContainer.new()
		meter_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meter_row.add_theme_constant_override("separation", 6)
		var meter := PersonCard.ActionMeter.new()
		meter.set_actions(crew.actions_left, CrewSystem.max_actions(crew))
		meter_row.add_child(meter)
		var n := HudBrass.caption("%d / %d" % [crew.actions_left, CrewSystem.max_actions(crew)])
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meter_row.add_child(n)
		col.add_child(meter_row)
		b.add_child(col)
		var idx := i
		b.pressed.connect(func():
			me.active_crew_idx = idx
			if _extorting():
				_end_extort()
				_on_extort_pressed()     ## re-aim with the new crew's reach
			_refresh_all())
		crew_strip.add_child(b)


func _build_personnel() -> void:
	personnel = PersonnelScreen.new()
	personnel.anchor_right = 1.0
	personnel.anchor_bottom = 1.0
	personnel.offset_left = GAP + ActionMenu.WIDTH + GAP
	personnel.offset_right = -GAP
	personnel.offset_top = GAP + TOP_H + GAP
	personnel.offset_bottom = -GAP - BOTTOM_H - GAP
	personnel.visible = false
	personnel.changed.connect(_refresh_all)
	personnel.closed.connect(_toggle_personnel)
	personnel.notice.connect(_notice)
	add_child(personnel)
	extort_area = ExtortArea.new(city_view)
	extort_area.picks_changed.connect(_extort_summary)
	extort_area.confirmed.connect(_confirm_extort)
	extort_area.cancelled.connect(_end_extort)
	city_view.add_child(extort_area)


func _toggle_personnel() -> void:
	if personnel.visible:
		personnel.visible = false
	else:
		_end_extort()
		_exit_target_mode()
		personnel.open()
	_refresh_all()


func _on_action_picked(id: String) -> void:
	## Pick an order in the menu, then aim it on the map. Picking the armed
	## order again puts it away.
	if id == target_action_id:
		_exit_target_mode()
		return
	if id == "extort" and _extorting():
		_end_extort()
		return
	_exit_target_mode()
	var why := _action_problem(id)
	if why != "":
		_on_turn_log(why)
		return
	if ActionCatalog.get_def(id).get("target", "") == "selection":
		if id == "extort":
			_on_extort_pressed()
		return
	target_kind = "act"
	target_action_id = id
	var me := GameState.get_player()
	_reach_map = CrewSystem.reachable_blocks(me, me.active_crew()) if me.has_crews() else {}
	target_label = ActionCatalog.action_name(id)
	patrol_path.clear()
	action_menu.set_active(id)
	city_view.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_on_turn_log("%s: %s" % [target_label, _aim_hint()])
	_set_status(_hover_text(_hot_block, -1))
	_refresh_grid_colors()


func _exit_target_mode() -> void:
	_end_extort()
	target_kind = ""
	target_action_id = ""
	target_label = ""
	patrol_path.clear()
	if action_menu != null:
		action_menu.set_active("")
	city_view.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_set_status("")
	_refresh_grid_colors()


func _on_order_activated(index: int) -> void:
	TurnManager.cancel_order(index)
	_clear_hover()
	_refresh_all()


func _on_end_turn_pressed() -> void:
	_end_extort()
	_exit_target_mode()
	heat_entries.clear()
	hover_block_id = ""
	var me := GameState.get_player()
	var before := {"cash": me.cash, "heat": me.heat, "muscle": me.total_strength}
	before.merge(_held_counts(me.gang_id))
	var week := GameState.current_turn + 1
	_mark_week_start()
	TurnManager.end_turn()
	results = TurnManager.last_results.duplicate()
	results.append_array(heat_entries)
	lens.last_week = results
	lens.open_lens("orders", "Last week")     ## the week's news, where the orders were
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
	var t := "[center][font_size=13][color=#6b5238]WEEK %d IN REVIEW[/color][/font_size]\n" % week
	t += "[font_size=18]Cash [b][color=%s]%s[/color][/b]     " % ["#21692a" if dc >= 0 else "#ad2a1f", HudStyle.signed_money(dc)]
	t += "Businesses [b]%s%d[/b]     " % ["+" if db >= 0 else "", db]
	if dk != 0:
		t += "Blocks [b][color=#8a6414]%s%d[/color][/b]     " % ["+" if dk > 0 else "", dk]
	t += "Heat [b][color=%s]%s%d[/color][/b][/font_size]\n" % ["#ad2a1f" if dh > 0.5 else "#21692a", "+" if dh >= 0 else "", int(round(dh))]
	t += "[font_size=13][color=#6b5238]%d orders went well, %d went badly.  Details: Last week tab.[/color][/font_size][/center]" % [wins, losses]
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
