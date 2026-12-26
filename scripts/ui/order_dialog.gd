extends PanelContainer
class_name OrderDialog
## Bottom middle of the map: the order being given. First it asks where; once
## there is a target it shows who goes, by day or by night, and the odds, and
## nothing is planned until you confirm.
##
## main.gd owns the order: it calls ask() or show_order() and hears the buttons.
## `mode` and `people` are what the player last chose here; main.gd puts them
## on the order.

signal confirmed
signal cancelled
signal changed

const WIDTH := 700.0
const FACES := 7

var mode := "loud"          ## stays as it was for the next order
var people := 1             ## actions to put on this order, one per person
var send: Deco.Hit          ## the confirm button, while there is something to confirm
var _list: VBoxContainer


func _init() -> void:
	add_theme_stylebox_override("panel", Deco.box(Deco.PAPER, Deco.BRASS, 4, 12, 16))
	custom_minimum_size.x = WIDTH
	mouse_filter = Control.MOUSE_FILTER_STOP
	_list = Deco.vbox(12)
	add_child(_list)
	visible = false


## No target yet: say what to click.
func ask(icon: Texture2D, text: String) -> void:
	_start()
	var row := Deco.hbox(14)
	row.add_child(Deco.Picture.new(icon, "icon", 48))
	row.add_child(Deco.label(text, 24, Deco.DARK, Deco.bold(), true))
	row.add_child(_cancel())
	_list.add_child(row)
	_fit()


## order: with its target, mode and cost. crew: null for the boss's money.
func show_order(order: Dictionary, crew: Crew, free_cash: int) -> void:
	_start()
	var me := GameState.get_player()
	var id := DetailPane.order_id(order)

	var top := Deco.hbox(14)
	top.add_child(Deco.Picture.new(Deco.order_icon(order), "icon", 64))
	var names := Deco.vbox(0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(Deco.label(ActionCatalog.action_name(id), 30, Deco.DARK, Deco.title()))
	var choice := DetailPane._choice(order)
	var where := Deco.label(DetailPane.order_target(order) + (". %s" % choice if choice != "" else ""), 22, Deco.FADED)
	where.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(where)
	top.add_child(names)
	var chance := ActionSystem.odds(order, me)
	var side := Deco.vbox(0)
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if chance >= 0.0:
		side.add_child(_right("%d%%" % int(round(chance * 100)), 34, Deco.GREEN_INK if chance >= 0.5 else Deco.RED_INK))
		side.add_child(_right("chance for each shop" if order.has("targets") and order["targets"].size() > 1 else "chance it comes off", 20, Deco.FADED))
	elif crew == null:
		var cost := ActionSystem.order_cost(order, me)
		side.add_child(_right(HudStyle.money(cost) if cost > 0 else "No cash now", 30, Deco.DARK if cost <= free_cash else Deco.RED_INK))
	else:
		side.add_child(_right(ActionSystem.effect_line(order, me), 22, Deco.DARK))
	top.add_child(side)
	_list.add_child(top)

	var has_modes := ActionCatalog.uses_mode(id)
	if crew != null or has_modes:
		var middle := Deco.hbox(18)
		if crew != null:
			_add_people(middle, order, crew)
		middle.add_child(Deco.spacer())
		if has_modes:
			middle.add_child(_mode_switch(crew == null))
		_list.add_child(middle)

	var last := Deco.hbox(12)
	last.add_child(Deco.label(_costs(order, crew), 21, Deco.FADED, null, true))
	last.add_child(_cancel())
	send = Deco.big(_send_text(order, crew), func(): confirmed.emit(), "Enter")
	last.add_child(send)
	_list.add_child(last)
	_fit()


func _start() -> void:
	Deco.clear(_list)
	send = null
	visible = true


func _fit() -> void:
	_shrink()
	_shrink.call_deferred()      ## again once wrapped lines know their height


## Back to the least height; it grows upwards from its bottom edge.
func _shrink() -> void:
	offset_top = offset_bottom


func _cancel() -> Deco.Hit:
	return Deco.big("Cancel", func(): cancelled.emit(), "Esc", true)


func _right(text: String, px: int, ink: Color) -> Label:
	var l := Deco.label(text, px, ink, Deco.bold())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


# ---------------------------------------------------------------- who goes

func _add_people(row: HBoxContainer, order: Dictionary, crew: Crew) -> void:
	var least := CrewSystem.base_cost(order)
	var most := CrewSystem.mob_room(crew, least)
	var cost: int = order["cost"]
	var going := people_going(order, crew)
	row.add_child(_step("-", cost > least, cost - 1, "Send one fewer"))
	var count := Deco.vbox(0)
	count.custom_minimum_size.x = 86
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for line in [[str(going), 32, Deco.DARK], ["person" if going == 1 else "people", 20, Deco.FADED]]:
		var l := Deco.label(line[0], line[1], line[2], Deco.bold())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.add_child(l)
	row.add_child(count)
	row.add_child(_step("+", cost < most, cost + 1,
			"Send one more: better odds, one more action" if cost < most else "Everyone who is free is going"))
	row.add_child(Faces.new(_line_up(order, crew), going))


## People an order takes. A car's extra action is not a person.
static func people_going(order: Dictionary, crew: Crew) -> int:
	return mini(order.get("cost", 1), crew.headcount() + crew.thugs)


func _step(text: String, on: bool, to: int, tip: String) -> Deco.Hit:
	var b := Deco.big(text, func():
		people = to
		changed.emit(), tip)
	b.custom_minimum_size.x = 56
	b.get_child(0).add_theme_font_size_override("font_size", 30)
	for style: StyleBoxFlat in [b.rest, b.lit]:
		style.content_margin_top = 6
		style.content_margin_bottom = 6
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not on
	return b


## Portraits in the order they'd be sent: the leader, the free, the busy, then
## thugs (null).
func _line_up(order: Dictionary, crew: Crew) -> Array:
	var key := TurnManager.order_key(order)
	var load := CrewSystem.order_load(TurnManager.pending_orders, crew.crew_id)
	var men := crew.people()
	men.sort_custom(func(a, b): return CrewSystem.fit_for(a, key) - 100.0 * load.get(a.person_id, 0) > CrewSystem.fit_for(b, key) - 100.0 * load.get(b.person_id, 0))
	var leader := CrewSystem.member(crew, order.get("gangster_id", -1))
	if leader != null:
		men.erase(leader)
		men.push_front(leader)
	var out: Array = men.map(func(g): return Portraits.of(g.person(), true))
	for i in crew.thugs:
		out.append(null)
	return out


class Faces extends Control:
	var faces: Array
	var going: int

	func _init(who: Array, n: int) -> void:
		faces = who
		going = n
		custom_minimum_size = Vector2(28 + 28 * mini(who.size(), OrderDialog.FACES), 56)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in range(mini(faces.size(), OrderDialog.FACES) - 1, -1, -1):
			var c := Vector2(28 + 28 * i, 28)
			draw_circle(c, 26.0, Deco.DARK if i < going else Deco.PAPER_LO)
			Deco.draw_face(self, faces[i], c, 23.0)
			if i >= going:
				draw_circle(c, 26.0, Color(Deco.PAPER, 0.72))


# ---------------------------------------------------------------- when

func _mode_switch(money: bool) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Deco.box(Color.TRANSPARENT, Deco.DARK, 3, 9, 3))
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := Deco.hbox(0)
	frame.add_child(row)
	for m: String in ["loud", "quiet"]:
		var on := m == mode
		var h := Deco.hbox(8)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		if not money:
			var pic := TextureRect.new()
			pic.texture = HudBrass.icon_tex("day" if m == "loud" else "night")
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.custom_minimum_size = Vector2(28, 28)
			h.add_child(pic)
		var word: String = ("Openly" if m == "loud" else "Quietly") if money else ActionCatalog.MODES[m]["name"]
		h.add_child(Deco.label(word, 23, Deco.PAPER if on else Deco.DARK, Deco.bold()))
		var b := Deco.Hit.new(h, Deco.box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 6, 8), Deco.box(Color(Deco.DARK, 0.14), Color.TRANSPARENT, 0, 6, 8), Deco.box(Deco.DARK, Color.TRANSPARENT, 0, 6, 8))
		b.on = on
		b.custom_minimum_size.x = 112
		b.tooltip_text = ActionCatalog.MODES[m]["tip"]
		b.pressed.connect(func():
			mode = m
			changed.emit())
		row.add_child(b)
	return frame


# ---------------------------------------------------------------- what it takes

func _costs(order: Dictionary, crew: Crew) -> String:
	var parts: Array = []
	if crew != null:
		parts.append("Uses %d of %d actions" % [order["cost"], crew.actions_left])
	var heat := int(round(ActionSystem.order_heat(order, GameState.get_player())))
	parts.append("no heat" if heat == 0 else "%+d heat" % heat)
	var line := ", ".join(parts)
	return line.left(1).to_upper() + line.substr(1) + "."


func _send_text(order: Dictionary, crew: Crew) -> String:
	if crew == null:
		return "Confirm"
	var n := people_going(order, crew)
	return "Send 1 person" if n == 1 else "Send %d people" % n
