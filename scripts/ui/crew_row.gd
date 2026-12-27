extends HBoxContainer
class_name CrewRow
## Bottom left of the map: the boss, then a round portrait per captain. The
## ring round a captain is his crew's week, one piece per action; brass ones
## are still to spend, and the number says how many.

const SPENT := Color("#33443c")

signal boss_picked
signal crew_picked(index: int)


func _init() -> void:
	add_theme_constant_override("separation", 14)
	alignment = BoxContainer.ALIGNMENT_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## who: "boss", a crew index, or "" for nobody.
func refresh(who: Variant) -> void:
	Deco.clear(self)
	var me := GameState.get_player()
	var boss := Cap.new(Deco.boss_face(), true)
	boss.on = who is String and who == "boss"
	boss.tooltip_text = "%s, you. Spend money from here." % me.boss_name
	boss.pressed.connect(func(): boss_picked.emit())
	add_child(boss)
	for i in me.crews.size():
		var crew: Crew = me.crews[i]
		var cap := Cap.new(Portraits.of(crew.captain.person(), true) if crew.captain != null else null, false)
		cap.left = crew.actions_left
		cap.total = maxi(CrewSystem.max_actions(crew), crew.actions_left)
		cap.on = who is int and who == i
		cap.tooltip_text = "%s: %d of %d actions left" % [crew.display_name(), crew.actions_left, cap.total]
		var idx := i
		cap.pressed.connect(func(): crew_picked.emit(idx))
		add_child(cap)


## A round portrait in its ring, w thick: a piece per action when there are any
## (brass ones still to spend), else plain brass. The map's faces use it too.
static func draw_cap(ci: CanvasItem, tex: Texture2D, c: Vector2, r: float, w: float, brass: int, pieces: int) -> void:
	ci.draw_circle(c, r, Deco.BG)
	for i in maxi(pieces, 1):
		var share := TAU / maxi(pieces, 1)
		var a := share * i - PI / 2
		var gap := 0.05 if pieces > 1 else 0.0
		ci.draw_arc(c, r - w * 0.5, a, a + share - gap, maxi(6, 60 / maxi(pieces, 1)), Deco.BRASS if i < brass or pieces == 0 else SPENT, w, true)
	Deco.draw_face(ci, tex, c, r - w * 1.5)


class Cap extends Control:
	signal pressed
	var face: Texture2D
	var boss := false
	var on := false
	var left := 0
	var total := 0
	var _over := false

	func _init(tex: Texture2D, is_boss: bool) -> void:
		face = tex
		boss = is_boss
		var px := 122.0 if boss else 106.0
		custom_minimum_size = Vector2(px, px + 6)
		size_flags_vertical = Control.SIZE_SHRINK_END
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func(): _over = true; queue_redraw())
		mouse_exited.connect(func(): _over = false; queue_redraw())

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			pressed.emit()

	func _draw() -> void:
		var r := size.x * 0.5 - 6.0
		var c := Vector2(size.x * 0.5, size.x * 0.5 + (0.0 if on or _over else 6.0))
		CrewRow.draw_cap(self, face, c, r, 8.0, 0 if boss else left, 0 if boss else total)
		if on:
			draw_arc(c, r + 2.5, 0, TAU, 60, Deco.INK, 4.0, true)
		if not boss:
			var b := c + Vector2(r * 0.68, r * 0.68)
			draw_circle(b, 17.0, Deco.INK)
			var t := str(left)
			var w := Deco.bold().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			draw_string(Deco.bold(), b + Vector2(-w * 0.5, 7), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#16110a"))
