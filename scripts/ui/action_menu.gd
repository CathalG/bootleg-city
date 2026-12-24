extends PanelContainer
class_name ActionMenu
## Top left of the map: what you can do with whatever is picked. A captain
## shows what his men can do, the boss what his money can do, a building only
## the orders that fit it. Nothing picked: the menu is away.
##
## main.gd owns the rules: it calls show_groups() with the actions and hears
## action_picked; `mode` is the Day / Night switch for orders planned next.

signal action_picked(id: String)
signal mode_changed(mode: String)

const WIDTH := 294.0
const TILE := Vector2(131, 78)

var mode := "loud"
var active_action := ""
var _list: VBoxContainer
var _tiles := {}                ## action id -> Hit


func _init() -> void:
	var bg := Deco.box(Deco.PANEL, Deco.BRASS, 0, 0, 11)
	bg.border_width_right = 3
	bg.border_width_bottom = 3
	bg.corner_radius_bottom_right = 16
	add_theme_stylebox_override("panel", bg)
	custom_minimum_size.x = WIDTH
	mouse_filter = Control.MOUSE_FILTER_STOP
	_list = Deco.vbox(7)
	add_child(_list)
	visible = false


## groups: [{title, night: show the Day / Night switch, note, actions: [{id, problem}]}]
func show_groups(groups: Array) -> void:
	Deco.clear(_list)
	_tiles.clear()
	visible = not groups.is_empty()
	for g in groups:
		if g.get("night", false):
			_list.add_child(_switch())
		_list.add_child(Deco.label(g["title"], 21, Deco.DIM, Deco.bold(), true))
		if g.get("note", "") != "":
			_list.add_child(Deco.label(g["note"], 20, Deco.INK, null, true))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 7)
		grid.add_theme_constant_override("v_separation", 7)
		for a in g["actions"]:
			grid.add_child(_tile(a["id"], a["problem"]))
		_list.add_child(grid)
	reset_size()
	reset_size.call_deferred()      ## again once wrapped lines know their height


func set_active(id: String) -> void:
	active_action = id
	for k in _tiles:
		_tiles[k].on = k == id
		_colour(_tiles[k], k == id)


func set_mode(m: String) -> void:
	mode = m
	mode_changed.emit(m)


func _switch() -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Deco.box(Color.TRANSPARENT, Deco.LINE, 3, 9, 3))
	var row := Deco.hbox(0)
	frame.add_child(row)
	for m in ["loud", "quiet"]:
		var on: bool = m == mode
		var h := Deco.hbox(9)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		var pic := _icon("day" if m == "loud" else "night", 30)
		if on:
			pic.modulate = Color(0.35, 0.3, 0.25)
		h.add_child(pic)
		h.add_child(Deco.label(ActionCatalog.MODES[m]["name"], 23, Deco.ON_BRASS if on else Deco.INK, Deco.bold()))
		var b := Deco.Hit.new(h, Deco.box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 6, 6), Deco.box(Deco.PANEL_HI, Color.TRANSPARENT, 0, 6, 6), Deco.box(Deco.BRASS, Color.TRANSPARENT, 0, 6, 6))
		b.on = on
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = ActionCatalog.MODES[m]["tip"]
		var mm: String = m
		b.pressed.connect(func(): set_mode(mm))
		row.add_child(b)
	return frame


func _icon(name: String, px: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = HudBrass.icon_tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	return t


func _tile(id: String, problem: String) -> Deco.Hit:
	var def := ActionCatalog.get_def(id)
	var v := Deco.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_icon(def["icon"], 36))
	var l := Deco.label(def["name"], 20, Deco.INK, Deco.bold())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var b := Deco.Hit.new(v, Deco.box(Color("#1d2e27"), Color.TRANSPARENT, 0, 8, 2), Deco.box(Deco.LINE, Color.TRANSPARENT, 0, 8, 2), Deco.box(Deco.BRASS, Color.TRANSPARENT, 0, 8, 2))
	b.custom_minimum_size = TILE
	b.disabled = problem != ""
	b.tooltip_text = "%s\n%s%s" % [def["tip"], "Costs cash, no actions" if ActionCatalog.is_money(id) else _heat_line(id), "\n\n" + problem if problem != "" else ""]
	b.pressed.connect(func(): action_picked.emit(id))
	_tiles[id] = b
	b.on = id == active_action
	_colour(b, b.on)
	return b


func _heat_line(id: String) -> String:
	if id == "extort":
		return "One action for every %d businesses, no heat" % CrewDefs.EXTORT_PER_ACTION
	var h := ActionCatalog.heat_for(id, mode)
	return "One action, " + ("no heat" if h <= 0.0 else ("about %d heat" % int(round(h)) if h >= 1.0 else "next to no heat"))


func _colour(tile: Deco.Hit, on: bool) -> void:
	var l: Label = tile.get_child(0).get_child(1)
	l.add_theme_color_override("font_color", Deco.ON_BRASS if on else Deco.INK)
