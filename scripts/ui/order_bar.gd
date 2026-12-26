extends PanelContainer
class_name OrderBar
## Along the bottom: the week's actions as a wheel, the stack of planned
## orders as cards, and Start week. Click a card to see or change the order.

signal order_picked(index: int)
signal order_hovered(index: int)          ## -1 when the mouse leaves
signal boss_page
signal start_week

const CARD := Vector2(129, 102)

var _pie: Deco.Pie
var _count: Label
var _heads: Label
var _stack: Control
var _go: Deco.Hit
var _go_word: Label
var _left: Deco.Hit
var _cards: Array[Card] = []


func _init() -> void:
	var bg := Deco.box(Deco.PANEL)
	bg.border_color = Deco.BRASS
	bg.border_width_top = 3
	bg.content_margin_top = 3
	add_theme_stylebox_override("panel", bg)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := Deco.hbox(0)
	add_child(row)

	_pie = Deco.Pie.new()
	_count = Deco.label("", 24)
	_heads = Deco.label("", 24)
	var lines := Deco.vbox(-2)
	lines.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lines.add_child(_count)
	lines.add_child(_heads)
	var wheel := Deco.hbox(16)
	wheel.add_child(_pie)
	wheel.add_child(lines)
	var normal := Deco.box(Color.TRANSPARENT)
	normal.border_color = Deco.LINE
	normal.border_width_right = 3
	normal.content_margin_left = 18
	normal.content_margin_right = 26
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Deco.PANEL_HI
	var left := Deco.Hit.new(wheel, normal, hover)
	left.tooltip_text = "One action per gangster and per car each week. Unspent actions are lost.\nYour own money moves cost none."
	left.pressed.connect(func(): boss_page.emit())
	_left = left
	row.add_child(left)

	_stack = Control.new()
	_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stack.clip_contents = true
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.resized.connect(_place)
	row.add_child(_stack)

	var word := Deco.label("Start week", 36, Deco.ON_BRASS, Deco.title())
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var g := Deco.box(Deco.BRASS)
	var gh := Deco.box(Deco.BRASS_HI)
	for s in [g, gh]:
		s.content_margin_left = 42
		s.content_margin_right = 42
	_go = Deco.Hit.new(word, g, gh)
	_go_word = word
	set_skipping(false)
	_go.pressed.connect(func(): start_week.emit())
	row.add_child(_go)


## While the week is being played out, the big button skips to its end.
func set_skipping(on: bool) -> void:
	_go_word.text = "Skip to end of week" if on else "Start week"
	_go.tooltip_text = "See the newspaper (Enter)" if on else "Carry out every order, collect the money and see what the police do (Enter)"
	_left.disabled = on


## picked: index of the order whose page is open, or -1.
func refresh(city_view: IsoCityView, picked: int) -> void:
	var me := GameState.get_player()
	_pie.put(me.actions_remaining(), maxi(me.max_actions(), me.actions_remaining()))
	_count.text = "%d action%s" % [me.actions_remaining(), "" if me.actions_remaining() == 1 else "s"]
	_heads.text = "%d gangster%s" % [CrewSystem.headcount(me), "" if CrewSystem.headcount(me) == 1 else "s"]
	Deco.clear(_stack)
	_cards.clear()
	for i in TurnManager.pending_orders.size():
		var card := Card.new(TurnManager.pending_orders[i], city_view)
		card.on = i == picked
		var idx := i
		card.pressed.connect(func(): order_picked.emit(idx))
		card.hovered.connect(func(over): order_hovered.emit(idx if over else -1))
		_stack.add_child(card)
		_cards.append(card)
	_stack.add_child(Slot.new())
	_place()


## Cards keep their size until they no longer fit, then they overlap.
func _place() -> void:
	var n := _stack.get_child_count()
	var y := (_stack.size.y - CARD.y) * 0.5 + 2.0
	var step := CARD.x + 12.0
	if n > 1:
		step = minf(step, (_stack.size.x - 36.0 - CARD.x) / (n - 1))
	for i in n:
		var c: Control = _stack.get_child(i)
		c.size = CARD
		c.position = Vector2(18.0 + i * step, y)


## A new card flies in from its building on the map (`from`, global) and lands on the stack.
func land(from: Vector2) -> void:
	if _cards.is_empty():
		return
	var card: Card = _cards[_cards.size() - 1]
	var ghost := Card.new(card.order, card.view)
	ghost.top_level = true
	ghost.z_index = 50
	ghost.size = CARD
	ghost.pivot_offset = CARD * 0.5
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ghost)
	var to := card.global_position
	ghost.global_position = from - CARD * 0.5
	ghost.scale = Vector2(0.4, 0.4)
	card.modulate.a = 0.0
	var t := ghost.create_tween()
	t.set_parallel(true)
	t.tween_property(ghost, "global_position", to, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(ghost, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.chain().tween_callback(_landed.bind(ghost))


func _landed(ghost: Card) -> void:
	ghost.queue_free()
	for c in _cards:            ## the stack may have been rebuilt since the card set off
		if c.order == ghost.order:
			c.modulate.a = 1.0


class Slot extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-2)
		var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			draw_dashed_line(pts[i], pts[(i + 1) % 4], Deco.LINE, 3.0, 9.0)


## One planned order: what, where, and who goes.
class Card extends Control:
	signal pressed
	signal hovered(on: bool)
	var order := {}
	var view: IsoCityView
	var on := false
	var _over := false
	var _place_tex: Texture2D
	var _face: Texture2D
	var _name := ""
	var _people := 0

	func _init(o: Dictionary, city_view: IsoCityView) -> void:
		order = o
		view = city_view
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var me := GameState.get_player()
		var id: String = o.get("action", o.get("type", ""))
		_name = ActionCatalog.action_name(id).get_slice(" ", 0) if ActionCatalog.is_money(id) else ActionCatalog.action_name(id)
		if o.has("targets") and o["targets"].size() > 1:
			_name += " %d" % o["targets"].size()
		var spot := DetailPane.order_lot(o)
		if not spot.is_empty():
			_place_tex = view.building_texture(spot[0].businesses[spot[1]])
		if TurnManager.is_money_order(o):
			_face = Deco.boss_face()
		else:
			var g := CrewSystem.find_gangster(me, o.get("gangster_id", -1))
			_face = Portraits.of(g.person(), true) if g != null else null
			_people = OrderDialog.people_going(o, TurnManager.order_crew(me, o))
		tooltip_text = DetailPane.order_line(o)
		mouse_entered.connect(func(): _over = true; queue_redraw(); hovered.emit(true))
		mouse_exited.connect(func(): _over = false; queue_redraw(); hovered.emit(false))

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			pressed.emit()

	func _draw() -> void:
		var up := Vector2(0, -5 if on or _over else 0)
		var r := Rect2(up, size)
		var night: bool = order.get("mode", "loud") == "quiet"
		draw_style_box(Deco.box(Color(0, 0, 0, 0.45), Color.TRANSPARENT, 0, 6), Rect2(r.position + Vector2(0, 5), r.size))
		draw_style_box(Deco.box(Deco.NIGHT if night else Deco.PAPER, Deco.BRASS if on else Color(0, 0, 0, 0.4), 4 if on else 1, 6), r)
		if _place_tex != null:
			var ts := _place_tex.get_size()
			var k := minf(78.0 / ts.x, 70.0 / ts.y)
			draw_texture_rect(_place_tex, Rect2(up + Vector2(size.x - 6 - (78.0 + ts.x * k) * 0.5, 74 - ts.y * k), ts * k), false, Color(1.0, 0.92, 0.8))
		var c := up + Vector2(28, 28)
		draw_circle(c, 22.0, Deco.DARK)
		var icon := Deco.order_icon(order)
		if icon != null:
			draw_texture_rect(icon, Rect2(c - Vector2(15, 15), Vector2(30, 30)), false)
		Deco.draw_face(self, _face, up + Vector2(size.x - 23, size.y - 23), 18.0)
		if _people > 1:          ## a mob: how many go
			var at := up + Vector2(size.x - 40, size.y - 40)
			draw_circle(at, 12.0, Deco.DARK)
			draw_string(Deco.bold(), at + Vector2(-12, 6), str(_people), HORIZONTAL_ALIGNMENT_CENTER, 24, 17, Deco.PAPER)
		draw_string(Deco.bold(), up + Vector2(8, size.y - 10), _name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 50, 19, Deco.DARK)
