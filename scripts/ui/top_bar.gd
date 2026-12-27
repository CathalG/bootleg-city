extends PanelContainer
class_name TopBar
## Across the top: influence with fear and popularity, police heat, cash, the
## map overlays, the week and the menu. Pale arcs and the "planned" lines show
## what this week's orders will add. Each part opens its page in the pane.

signal open_page(kind: String)
signal overlay_picked(id: String)

const OVERLAYS := [
	{"id": "turf", "icon": "territory", "name": "Territory"},
	{"id": "heat", "icon": "heat", "name": "Heat"},
	{"id": "mood", "icon": "assault", "name": "Fear and goodwill"},
	{"id": "rivals", "icon": "rivals", "name": "Rivals"},
]

const HEAT_ALARM := Color("#f08a70")        ## Deco.RED is too dark to read this small on the bar

var _influence: Deco.Dial
var _fear: Deco.Meter
var _popularity: Deco.Meter
var _heat: Deco.Dial
var _heat_value: Label
var _heat_note: Label
var _cash_value: Label
var _cash_note: Label
var _week: Label
var _date: Label
var _overlays := {}              ## id -> Hit


func _init() -> void:
	var bg := Deco.box(Deco.PANEL)
	bg.border_color = Deco.BRASS
	bg.border_width_bottom = 3
	bg.content_margin_left = 10
	bg.content_margin_bottom = 3
	add_theme_stylebox_override("panel", bg)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := Deco.hbox(4)
	add_child(row)

	_influence = Deco.Dial.new()
	var bars := GridContainer.new()
	bars.columns = 2
	bars.add_theme_constant_override("h_separation", 10)
	bars.add_theme_constant_override("v_separation", 0)
	bars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fear = Deco.Meter.new(0, Deco.FEAR, Color("#08100d"), Vector2(126, 13))
	_popularity = Deco.Meter.new(0, Deco.BLUE, Color("#08100d"), Vector2(126, 13))
	bars.add_child(Deco.label("Fear", 20))
	bars.add_child(_fear)
	bars.add_child(Deco.label("Popularity", 20))
	bars.add_child(_popularity)
	row.add_child(_part([_influence, bars], "influence", "Influence: how big a name you are. Fear and popularity both build it."))

	_heat = Deco.Dial.new()
	_heat.colour = Deco.RED
	_heat.icon = HudBrass.icon_tex("heat")
	_heat_value = Deco.label("0", 28, Deco.INK, Deco.bold())
	_heat_note = Deco.label("Heat", 20, Deco.DIM)
	row.add_child(_part([_heat, _two(_heat_value, _heat_note)], "heat", "How badly the police want you."))

	var coins := TextureRect.new()
	coins.texture = HudBrass.icon_tex("cash")
	coins.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coins.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coins.custom_minimum_size = Vector2(44, 44)
	_cash_value = Deco.label("$0", 28, Deco.INK, Deco.bold())
	_cash_note = Deco.label("", 20, Deco.DIM)
	row.add_child(_part([coins, _two(_cash_value, _cash_note)], "cash", "What's in the safe, and what a normal week brings."))

	row.add_child(Deco.spacer())
	for o in OVERLAYS:
		var pic := TextureRect.new()
		pic.texture = HudBrass.icon_tex(o["icon"])
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(42, 42)
		var b := Deco.Hit.new(pic, Deco.box(Color.TRANSPARENT, Color.TRANSPARENT, 3, 8, 11), Deco.box(Deco.PANEL_HI, Color.TRANSPARENT, 3, 8, 11),
				Deco.box(Deco.PANEL_HI, Deco.BRASS, 3, 8, 11))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.tooltip_text = "Map overlay: %s" % o["name"].to_lower()
		var id: String = o["id"]
		b.pressed.connect(func(): overlay_picked.emit(id))
		_overlays[id] = b
		row.add_child(b)

	_week = Deco.label("Week 1", 32, Deco.DARK, Deco.title())
	_date = Deco.label("", 22, Deco.DARK)
	var when := Deco.hbox(16)
	when.add_child(_week)
	when.add_child(_date)
	var card := PanelContainer.new()
	var paper := Deco.box(Deco.PAPER)
	paper.content_margin_left = 22
	paper.content_margin_right = 22
	card.add_theme_stylebox_override("panel", paper)
	card.add_child(when)
	var gap := Control.new()
	gap.custom_minimum_size.x = 8
	row.add_child(gap)
	row.add_child(card)

	var gear := TextureRect.new()
	gear.texture = HudBrass.icon_tex("options")
	gear.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gear.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gear.custom_minimum_size = Vector2(40, 40)
	row.add_child(_part([gear], "menu", "Menu: sound, day and night, quit."))


func _two(top: Label, under: Label) -> VBoxContainer:
	var v := Deco.vbox(-6)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(top)
	v.add_child(under)
	return v


func _part(contents: Array, page: String, tip: String) -> Deco.Hit:
	var h := Deco.hbox(13)
	for c: Control in contents:
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(c)
	var normal := Deco.box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 8)
	var hover := Deco.box(Deco.PANEL_HI, Color.TRANSPARENT, 0, 8)
	for s in [normal, hover]:
		s.content_margin_left = 15
		s.content_margin_right = 15
	var b := Deco.Hit.new(h, normal, hover)
	b.tooltip_text = tip
	b.pressed.connect(func(): open_page.emit(page))
	return b


func set_overlay(id: String) -> void:
	for k in _overlays:
		_overlays[k].on = k == id


func refresh() -> void:
	var me := GameState.get_player()
	var infl := CrewSystem.influence(me)
	_influence.put(InfluenceDefs.progress(infl), 0.0, str(InfluenceDefs.tier_of(infl) + 1))
	_fear.set_ratio(me.reputation)
	_popularity.set_ratio(me.popularity)

	var plan := ActionSystem.pending_heat(TurnManager.pending_orders, me)
	_heat.put(me.heat / 100.0, plan / 100.0)
	_heat_value.text = str(int(round(me.heat)))
	var risk := HeatSystem.stage(HeatSystem.forecast(me, TurnManager.pending_orders))
	_heat_note.text = "%+d planned" % int(round(plan)) if absf(plan) >= 0.5 else "Heat"
	if risk >= 2:
		_heat_note.text = "Raids likely" if risk == 2 else "They'll take you in"
	_heat_note.add_theme_color_override("font_color", HEAT_ALARM if risk >= 2 else Deco.DIM)

	var spend := ActionSystem.pending_cash(TurnManager.pending_orders, me)
	_cash_value.text = HudStyle.money(me.cash)
	_cash_note.text = "-%s planned" % HudStyle.money(spend) if spend > 0 else "%s a week" % HudStyle.signed_money(TurnManager.income_breakdown(me.gang_id)["net"])
	_week.text = "Week %d" % (GameState.current_turn + 1)
	_date.text = HudStyle.date_for_turn(GameState.current_turn)
