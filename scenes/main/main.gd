extends Control
## V1 UI (still bare, no art). Plan the week: drag a square over blocks, then
## queue orders. Nothing resolves until End Turn; the results of last turn's
## orders are listed on the right, and hovering an entry highlights where it
## happened on the grid.

var selected_block: Block = null              ## primary block (info panel, single-target orders)
var selected_blocks: Array[Block] = []        ## everything inside the drag square
var hover_block_id: String = ""               ## block highlighted from a list entry
var hover_slot_idx := -1                      ## slot highlighted from a list entry (-1: whole block)

var target_kind := ""                         ## "", "soften" or "siege": waiting for a click on one business
var target_action = 0
var target_button: Button = null
var target_label := ""
var _hot_view: BlockView = null               ## block under the mouse
var hover_label: Label

var _dragging := false
var _drag_removing := false
var _drag_button := 0
var _base_selection: Array[Block] = []
var _drag_start := Vector2.ZERO
var _drag_now := Vector2.ZERO

var grid_buttons: Dictionary = {}   ## block_id -> BlockView
var heat_entries: Array = []        ## heat/raid news gathered while a turn resolves
var results: Array = []             ## last turn's results (copied from TurnManager + heat news)
var log_lines: Array[String] = []

var selection_overlay: Control
var orders_list: ItemList
var results_list: ItemList

@onready var grid_container: GridContainer = $HSplit/GridPanel/GridContainer
@onready var info_label: RichTextLabel = $HSplit/SidePanel/InfoLabel
@onready var log_label: RichTextLabel = $HSplit/SidePanel/LogLabel
@onready var gang_status_label: RichTextLabel = $HSplit/SidePanel/GangStatusLabel
@onready var side_panel: VBoxContainer = $HSplit/SidePanel

@onready var btn_extort: Button = $HSplit/SidePanel/Actions/BtnExtort
@onready var btn_siege: Button = $HSplit/SidePanel/Actions/BtnSiege
@onready var btn_intimidate: Button = $HSplit/SidePanel/Actions/BtnIntimidate
@onready var btn_assault: Button = $HSplit/SidePanel/Actions/BtnAssault
@onready var btn_trash: Button = $HSplit/SidePanel/Actions/BtnTrash
@onready var btn_bribe: Button = $HSplit/SidePanel/Actions/BtnBribe
@onready var btn_end_turn: Button = $HSplit/SidePanel/Actions/BtnEndTurn


func _ready() -> void:
	GameState.reset_new_game()
	EventBus.heat_event.connect(_on_heat_event)

	btn_extort.pressed.connect(_on_extort_pressed)
	btn_siege.pressed.connect(func(): _on_target_button(btn_siege, "siege", 0, "Attack"))
	btn_intimidate.pressed.connect(func(): _on_target_button(btn_intimidate, "soften", ActionDefs.Action.INTIMIDATE, "Intimidate"))
	btn_assault.pressed.connect(func(): _on_target_button(btn_assault, "soften", ActionDefs.Action.ASSAULT, "Assault"))
	btn_trash.pressed.connect(func(): _on_target_button(btn_trash, "soften", ActionDefs.Action.TRASH, "Trash"))
	for tb in [btn_siege, btn_intimidate, btn_assault, btn_trash]:
		tb.toggle_mode = true
	btn_bribe.pressed.connect(_on_bribe_pressed)
	btn_end_turn.pressed.connect(_on_end_turn_pressed)

	btn_extort.text = "Extort block(s)"
	btn_siege.text = "Attack front..."
	btn_intimidate.text = "Intimidate..."
	btn_assault.text = "Assault..."
	btn_trash.text = "Trash/Torch..."
	btn_bribe.text = "Bribe cops ($500)"
	_fit_side_panel()
	_build_lists()
	_build_grid()
	_apply_layout()
	get_viewport().size_changed.connect(_apply_layout)
	_refresh_all()


# ---------------------------------------------------------------- build

func _apply_layout() -> void:
	## Size the blocks so the whole map fits the window height, and give the map
	## panel exactly the width it needs; the side panel takes the rest.
	var vp := get_viewport_rect().size
	var gap := 4.0
	var side := clampi(int((vp.y - 40.0 - gap * (GameState.GRID_HEIGHT - 1)) / GameState.GRID_HEIGHT), 56, 140)
	for view in grid_buttons.values():
		view.custom_minimum_size = Vector2(side, side)
		view.queue_redraw()
	var map_width := GameState.GRID_WIDTH * side + gap * (GameState.GRID_WIDTH - 1) + 24.0
	$HSplit.split_offset = int(minf(map_width, vp.x * 0.62))


func _fit_side_panel() -> void:
	## Keep the right-hand panel inside the window: it scrolls vertically if it
	## has to, never grows sideways, and the action buttons sit in two columns.
	var hsplit: HSplitContainer = $HSplit
	var index := side_panel.get_index()
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hsplit.remove_child(side_panel)
	hsplit.add_child(scroll)
	hsplit.move_child(scroll, index)
	scroll.add_child(side_panel)
	side_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	for label in [gang_status_label, info_label, log_label]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 0
		label.scroll_active = false
	gang_status_label.custom_minimum_size.y = 0
	info_label.custom_minimum_size.y = 0

	var actions: Control = btn_end_turn.get_parent()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for b in [btn_extort, btn_siege, btn_intimidate, btn_assault, btn_trash, btn_bribe]:
		b.get_parent().remove_child(b)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	var actions_index := actions.get_index()
	hover_label = Label.new()
	hover_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hover_label.custom_minimum_size = Vector2(0, 44)
	hover_label.text = "Hover a business for details."
	side_panel.add_child(hover_label)
	side_panel.move_child(hover_label, actions_index)
	side_panel.add_child(grid)
	side_panel.move_child(grid, actions_index + 1)
	btn_end_turn.size_flags_horizontal = Control.SIZE_EXPAND_FILL



func _build_lists() -> void:
	log_label.custom_minimum_size = Vector2(0, 40)
	log_label.size_flags_vertical = Control.SIZE_FILL

	var anchor_index := log_label.get_index()

	var orders_title := Label.new()
	orders_title.text = "Orders this turn (double-click to cancel)"
	side_panel.add_child(orders_title)
	side_panel.move_child(orders_title, anchor_index)

	orders_list = ItemList.new()
	orders_list.custom_minimum_size = Vector2(0, 90)
	orders_list.size_flags_vertical = Control.SIZE_FILL
	orders_list.item_activated.connect(_on_order_activated)
	orders_list.gui_input.connect(func(e): _on_list_hover(orders_list, e))
	orders_list.mouse_exited.connect(_clear_hover)
	side_panel.add_child(orders_list)
	side_panel.move_child(orders_list, anchor_index + 1)

	var results_title := Label.new()
	results_title.text = "Last turn's outcomes (hover to locate)"
	side_panel.add_child(results_title)
	side_panel.move_child(results_title, anchor_index + 2)

	results_list = ItemList.new()
	results_list.custom_minimum_size = Vector2(0, 170)
	results_list.size_flags_vertical = Control.SIZE_FILL
	results_list.gui_input.connect(func(e): _on_list_hover(results_list, e))
	results_list.mouse_exited.connect(_clear_hover)
	side_panel.add_child(results_list)
	side_panel.move_child(results_list, anchor_index + 3)


func _build_grid() -> void:
	grid_container.columns = GameState.GRID_WIDTH
	grid_container.mouse_filter = Control.MOUSE_FILTER_STOP
	grid_container.gui_input.connect(_on_grid_input)
	grid_container.mouse_exited.connect(_clear_mouse_hover)
	for y in range(GameState.GRID_HEIGHT):
		for x in range(GameState.GRID_WIDTH):
			var block: Block = GameState.grid.get_block(x, y)
			var view := BlockView.new()
			view.block = block
			view.grid = GameState.grid
			view.custom_minimum_size = Vector2(66, 66)
			view.mouse_filter = Control.MOUSE_FILTER_IGNORE   ## the grid container handles click and drag
			grid_container.add_child(view)
			grid_buttons[block.block_id] = view

	# Overlay that draws the drag square. It is a sibling of the grid inside
	# the PanelContainer, so it fills the same area and shares its coordinates.
	selection_overlay = Control.new()
	selection_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selection_overlay.draw.connect(_draw_selection_square)
	grid_container.get_parent().add_child(selection_overlay)


func _draw_selection_square() -> void:
	if not _dragging:
		return
	var r := Rect2(_drag_start, Vector2.ZERO).expand(_drag_now)
	if r.size.length() < 6.0:
		return
	var c := Color(1.0, 0.4, 0.4) if _drag_removing else Color.WHITE
	selection_overlay.draw_rect(r, Color(c.r, c.g, c.b, 0.12), true)
	selection_overlay.draw_rect(r, Color(c.r, c.g, c.b, 0.9), false, 2.0)


# ---------------------------------------------------------------- refresh

func _refresh_all() -> void:
	_refresh_grid_colors()
	_refresh_info_panel()
	_refresh_gang_status()
	_refresh_orders_list()
	_refresh_results_list()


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
	for block_id in grid_buttons.keys():
		var view: BlockView = grid_buttons[block_id]
		view.selected = selected_blocks.has(view.block)
		view.hovered = block_id == hover_block_id
		view.focus_slot = hover_slot_idx if block_id == hover_block_id else -1
		view.hot = view == _hot_view
		view.target_mode = target_kind != ""
		view.valid_slots = []
		if target_kind != "":
			for i in range(view.block.businesses.size()):
				if TurnManager.target_valid(view.block, i, me, target_kind):
					view.valid_slots.append(i)
		view.marked_slots = []
		if marked.has(block_id):
			view.marked_slots.assign(marked[block_id])
		view.block_marked = block_orders.has(block_id)
		view.queue_redraw()


func _refresh_info_panel() -> void:
	if selected_block == null:
		info_label.text = "[b]Click a block, or drag a square over several.[/b]"
		return

	var text := "[b]Block %s[/b]  (hostility to you: %d%%)\n" % [selected_block.block_id, int(round(TerritorySystem.hostility_for(selected_block, GameState.get_player(), GameState.grid) * 100.0))]
	if selected_blocks.size() > 1:
		text += "%d blocks selected\n" % selected_blocks.size()
	if TerritorySystem.can_operate_in(selected_block, GameState.get_player(), GameState.grid):
		text += "[color=#8fd18f]You can operate here.[/color]\n"
	else:
		text += "[color=#e07070]Locked: needs a neighbouring block you fully control.[/color]\n"
	var me := GameState.player_gang_id
	var held := 0
	for b in selected_block.businesses:
		if b.is_controlled_by(me):
			held += 1
	var full_neighbours := 0
	for adj in GameState.grid.get_adjacent_blocks(selected_block.grid_x, selected_block.grid_y):
		if TerritorySystem.is_fully_controlled(adj, me):
			full_neighbours += 1
	text += "[color=gray](debug: you hold %d here, %d fully controlled neighbours)[/color]\n" % [held, full_neighbours]
	for i in range(selected_block.businesses.size()):
		var b: Business = selected_block.businesses[i]
		text += "\n[%d] %s - %s" % [i, BusinessDefs.display_name(b.econ_type), Business.Status.keys()[b.status].capitalize()]
		if b.owner_gang_id != "":
			var g: GangData = GameState.get_gang(b.owner_gang_id)
			text += " (%s)" % (g.display_name if g else b.owner_gang_id)
		text += "  earns $%d, pays $%d" % [b.gross_income, b.base_protection_revenue]
		if b.status == Business.Status.RESISTING:
			text += " [resist: %.2f]" % b.resistance
		if b.status == Business.Status.FRONT:
			text += " [garrison: %d]" % b.garrison_strength
	text += "\n[color=gray]Centre: empty (racket site)[/color]"
	info_label.text = text


func _refresh_gang_status() -> void:
	var text := "[b]Turn %d[/b]\n\n" % GameState.current_turn
	for gang_id in ["player", "ai_0", "ai_1", "ai_2"]:
		var g: GangData = GameState.get_gang(gang_id)
		if g == null:
			continue
		var flow := TurnManager.income_breakdown(gang_id)
		var dead: bool = g.is_eliminated and not g.is_player
		if g.is_player:
			text += "[b]%s[/b]   [font_size=20][b]Cash $%d[/b][/font_size]\n" % [g.display_name, g.cash]
			text += "Income per turn:  legal [color=#8fd18f]$%d[/color]  +  illegal [color=#e0a060]$%d[/color]  -  upkeep [color=#e07070]$%d[/color]  =  net [b]%s$%d[/b]\n" % [flow["legal"], flow["illegal"], flow["upkeep"], "+" if flow["net"] >= 0 else "-", absi(flow["net"])]
			text += "str:%d  heat:%.0f  actions:%d/%d\n\n" % [g.total_strength, g.heat, g.actions_left, g.max_actions()]
		else:
			var line := "[b]%s[/b]  $%d (%s$%d/turn)  str:%d  heat:%.0f" % [g.display_name, g.cash, "+" if flow["net"] >= 0 else "-", absi(flow["net"]), g.total_strength, g.heat]
			text += ("[color=gray]%s  WIPED OUT[/color]\n" % line) if dead else (line + "\n")
	gang_status_label.text = text


func _order_text(o: Dictionary) -> String:
	match o["type"]:
		"extort": return "Extort every non-paying business at %s" % o["block_id"]
		"siege": return "Attack %s at %s" % [o.get("label", "front"), o["block_id"]]
		"soften": return "%s %s at %s" % [ActionDefs.action_name(o["action"]), o.get("label", "business"), o["block_id"]]
		"bribe": return "Bribe the police"
	return "?"


func _refresh_orders_list() -> void:
	orders_list.clear()
	for o in TurnManager.pending_orders:
		var i := orders_list.add_item(_order_text(o))
		orders_list.set_item_metadata(i, {"block": o.get("block_id", ""), "slot": o.get("slot", -1)})


func _refresh_results_list() -> void:
	results_list.clear()
	for r in results:
		var i := results_list.add_item(r["text"])
		results_list.set_item_metadata(i, {"block": r["block_id"], "slot": -1})
		var color := Color(0.65, 0.65, 0.65)
		if r["gang_id"] == GameState.player_gang_id:
			color = Color(0.45, 0.9, 0.5) if r["ok"] else Color(1.0, 0.5, 0.45)
		results_list.set_item_custom_fg_color(i, color)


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
	for view in grid_buttons.values():
		view.hover_slot = -1
	_hot_view = null
	hover_label.text = "Hover a business for details."
	_refresh_grid_colors()


## Track what is under the mouse: highlights the block and slot, and shows
## the business details in the line above the action buttons.
func _update_mouse_hover(pos: Vector2) -> void:
	var new_hot: BlockView = null
	var slot := -1
	for block_id in grid_buttons.keys():
		var v: BlockView = grid_buttons[block_id]
		if Rect2(v.position, v.size).has_point(pos):
			new_hot = v
			slot = v.slot_at(pos - v.position)
			break
	for v in grid_buttons.values():
		v.hover_slot = -1
	_hot_view = new_hot
	if new_hot != null:
		new_hot.hover_slot = slot
	hover_label.text = _hover_text(new_hot, slot)
	_refresh_grid_colors()


func _hover_text(view: BlockView, slot: int) -> String:
	var prefix := ""
	if target_kind != "":
		prefix = "%s: " % target_label
	if view == null:
		return prefix + ("click a business, right-click or Esc to cancel." if target_kind != "" else "Hover a business for details.")
	if slot < 0:
		return "%sBlock %s" % [prefix, view.block.block_id]
	var b: Business = view.block.businesses[slot]
	var text := "%s (block %s): %s" % [BusinessDefs.display_name(b.econ_type), view.block.block_id, Business.Status.keys()[b.status].capitalize()]
	if b.owner_gang_id != "":
		var g: GangData = GameState.get_gang(b.owner_gang_id)
		text += ", %s" % (g.display_name if g else b.owner_gang_id)
	text += "  earns $%d, pays $%d" % [b.gross_income, b.base_protection_revenue]
	if b.status == Business.Status.RESISTING:
		text += "  resist %.2f" % b.resistance
	if b.status == Business.Status.FRONT:
		text += "  garrison %d" % b.garrison_strength
	if target_kind != "":
		text = prefix + text + ("" if TurnManager.target_valid(view.block, slot, GameState.player_gang_id, target_kind) else "  [not a valid target]")
	return text


# ---------------------------------------------------------------- selection

func _block_at(pos: Vector2) -> Block:
	for block_id in grid_buttons.keys():
		var btn: BlockView = grid_buttons[block_id]
		if Rect2(btn.position, btn.size).has_point(pos):
			return GameState.grid.blocks[block_id]
	return null


func _blocks_in_drag() -> Array[Block]:
	var found: Array[Block] = []
	var r := Rect2(_drag_start, Vector2.ZERO).expand(_drag_now)
	if r.size.length() < 6.0:
		var single := _block_at(_drag_start)
		if single != null:
			found.append(single)
	else:
		for block_id in grid_buttons.keys():
			var btn: BlockView = grid_buttons[block_id]
			if Rect2(btn.position, btn.size).intersects(r):
				found.append(GameState.grid.blocks[block_id])
	return found


func _update_selection() -> void:
	## Left-drag adds the squared blocks to what was already selected;
	## right-drag removes them.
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
			_base_selection.assign(selected_blocks)
			_update_selection()
		elif not event.pressed and event.button_index == _drag_button:
			_dragging = false
		selection_overlay.queue_redraw()
		_refresh_grid_colors()
		_refresh_info_panel()
	elif event is InputEventMouseMotion:
		if _dragging:
			_drag_now = event.position
			_update_selection()
			selection_overlay.queue_redraw()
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
			var block := _block_at(event.position)
			if block == null:
				return
			var view: BlockView = grid_buttons[block.block_id]
			var slot := view.slot_at(event.position - view.position)
			if slot < 0 or not TurnManager.target_valid(block, slot, GameState.player_gang_id, target_kind):
				_on_turn_log("Not a valid target for %s." % target_label)
				return
			var biz: Business = block.businesses[slot]
			var order := {"type": target_kind, "block_id": block.block_id, "slot": slot, "label": BusinessDefs.display_name(biz.econ_type).to_lower()}
			if target_kind == "soften":
				order["action"] = target_action
			if not TurnManager.queue_order(order):
				_on_turn_log("Out of actions this turn.")
				return
			_refresh_all()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if target_kind != "":
			_exit_target_mode()
			return
		selected_blocks.clear()
		selected_block = null
		_refresh_grid_colors()
		_refresh_info_panel()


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
			_on_turn_log("Out of actions this turn.")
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
	grid_container.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_on_turn_log("%s: click a business on the map. Right-click or Esc to cancel." % label)
	hover_label.text = _hover_text(_hot_view, -1)
	_refresh_grid_colors()


func _exit_target_mode() -> void:
	if target_button != null:
		target_button.set_pressed_no_signal(false)
	target_kind = ""
	target_button = null
	target_label = ""
	grid_container.mouse_default_cursor_shape = Control.CURSOR_ARROW
	hover_label.text = "Hover a business for details."
	_refresh_grid_colors()


func _on_bribe_pressed() -> void:
	if not TurnManager.queue_order({"type": "bribe", "block_id": ""}):
		_on_turn_log("Out of actions this turn.")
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
	TurnManager.end_turn()
	results = TurnManager.last_results.duplicate()
	results.append_array(heat_entries)
	log_lines.clear()
	log_label.text = ""
	_refresh_all()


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
	log_lines.append(message)
	if log_lines.size() > 4:
		log_lines.pop_front()
	log_label.text = "\n".join(log_lines)
