extends PanelContainer
class_name PersonnelScreen
## The outfit's personnel ledger (P): one page per crew with its captain and
## gangsters as cards, their weapons, vehicles and this week's thugs; and a
## Recruits page with the pool of people willing to sign on.
## Emits `changed` after anything that spends money or moves people.

signal changed
signal closed
signal notice(message: String)

var tabs: TabContainer
var crews_page: VBoxContainer
var recruits_page: VBoxContainer
var summary: Label
var _hire_crew_idx := 0


func _init() -> void:
	add_theme_stylebox_override("panel", HudBrass.frame_box("leather", 14))
	mouse_filter = Control.MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(HudBrass.Icon.new("muscle", 34))
	var title := HudBrass.value(26)
	title.text = "PERSONNEL"
	title.add_theme_color_override("font_color", HudBrass.BRASS_HI)
	head.add_child(title)
	summary = HudBrass.value(15)
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(summary)
	var close := Button.new()
	close.text = "Close  (P)"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): closed.emit())
	head.add_child(close)
	col.add_child(head)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(tabs)
	crews_page = _page("Crews")
	recruits_page = _page("Recruits")


func _page(name_: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = name_
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	scroll.add_child(v)
	tabs.add_child(scroll)
	return v


func open(page := 0) -> void:
	visible = true
	tabs.current_tab = page
	refresh()


func refresh() -> void:
	if not visible:
		return
	var me := GameState.get_player()
	summary.text = "Cash %s   ·   wages %s a week   ·   %d people in %d crew%s   ·   influence %d" % [
		HudStyle.money(me.cash), HudStyle.money(CrewSystem.wages(me)), CrewSystem.headcount(me),
		me.crews.size(), "" if me.crews.size() == 1 else "s", CrewSystem.influence(me)]
	_build_crews(me)
	_build_recruits(me)


func _after(err: String) -> void:
	if err != "":
		notice.emit(err)
	changed.emit()
	refresh.call_deferred()     ## not while the pressed button is still emitting


func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


# ---------------------------------------------------------------- crews

func _build_crews(me: GangData) -> void:
	_clear(crews_page)
	for i in me.crews.size():
		crews_page.add_child(_crew_panel(me, me.crews[i], i))
	if me.in_custody.size() > 0:
		var names := []
		for id in me.in_custody:
			names.append(GameState.population.get_person(id).full_name())
		var l := HudBrass.value(14)
		l.add_theme_color_override("font_color", HudBrass.PARCH_INK)
		l.text = "In police custody: " + ", ".join(names)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		crews_page.add_child(l)


func _crew_panel(me: GangData, crew: Crew, idx: int) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", HudBrass.frame_box("leather", 12))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var name_l := HudBrass.value(22)
	name_l.text = crew.display_name().to_upper()
	name_l.add_theme_color_override("font_color", HudBrass.BRASS_HI)
	head.add_child(name_l)
	var meter := PersonCard.ActionMeter.new()
	meter.set_actions(crew.actions_left, CrewSystem.max_actions(crew))
	head.add_child(meter)
	var stats := HudBrass.value(14)
	stats.text = "%d / %d actions   ·   strength %d   ·   wages %s a week   ·   reach %s" % [
		crew.actions_left, CrewSystem.max_actions(crew), int(round(CrewSystem.strength(crew))),
		HudStyle.money(_crew_wages(crew)), "own turf" if CrewSystem.reach(crew) == 0 else "+%d blocks" % CrewSystem.reach(crew)]
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(stats)
	var active := Button.new()
	active.toggle_mode = true
	active.focus_mode = Control.FOCUS_NONE
	active.button_pressed = me.active_crew_idx == idx
	active.text = "Giving orders" if active.button_pressed else "Give orders"
	active.tooltip_text = "New orders on the map go to this crew."
	active.pressed.connect(func():
		me.active_crew_idx = idx
		_after(""))
	head.add_child(active)
	col.add_child(head)

	var mods := HudBrass.caption("Captain's touch:  extort %s  ·  violence %s  ·  bribes %s  ·  scouting %s" % [
		_pct(CrewSystem.action_modifier(crew, "extort")), _pct(CrewSystem.action_modifier(crew, "assault")),
		_pct(CrewSystem.action_modifier(crew, "bribe")), _pct(CrewSystem.action_modifier(crew, "scout"))])
	col.add_child(mods)

	var cards := HFlowContainer.new()
	cards.add_theme_constant_override("h_separation", 10)
	cards.add_theme_constant_override("v_separation", 10)
	for g in crew.people():
		cards.add_child(_member_card(me, crew, g))
	col.add_child(cards)

	col.add_child(_gear_row(me, crew))
	return panel


func _crew_wages(crew: Crew) -> int:
	var w := 0
	for g in crew.people():
		w += g.wage
	return w


static func _pct(m: float) -> String:
	var p := int(round((m - 1.0) * 100.0))
	return "%+d%%" % p if p != 0 else "±0"


func _member_card(me: GangData, crew: Crew, g: Gangster) -> Control:
	var p := g.person()
	var weeks := GameState.current_turn - g.hired_turn
	var card := PersonCard.new(p, g.wage, g.is_captain, "with you %d week%s" % [weeks, "" if weeks == 1 else "s"], true)
	var pid := g.person_id
	if not g.is_captain:
		card.actions.add_child(PersonCard.card_button("Make captain", "Give him a crew of his own (%s, and +%s a week)." % [HudStyle.money(CrewDefs.PROMOTE_COST), HudStyle.money(CrewDefs.CAPTAIN_WAGE_BONUS)],
			func(): _after(CrewSystem.promote(me, pid))))
		for other in me.crews:
			if other != crew:
				var to: Crew = other
				card.actions.add_child(PersonCard.card_button("To %s" % other.captain.last_name(), "Move him to the %s." % other.display_name(),
					func(): _after(CrewSystem.move(me, pid, to))))
	card.actions.add_child(PersonCard.card_button("Let go", "Take him off the payroll.", func(): _after(CrewSystem.dismiss(me, pid))))
	return card


func _gear_row(me: GangData, crew: Crew) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)

	var w_line := HBoxContainer.new()
	w_line.add_theme_constant_override("separation", 6)
	var wl := HudBrass.value(14)
	wl.text = "Weapons: %s  (power %d)" % [_list(crew.weapons, CrewDefs.WEAPONS), int(CrewSystem.weapon_power(crew))]
	wl.custom_minimum_size.x = 420
	w_line.add_child(wl)
	for k in CrewDefs.WEAPONS:
		var def: Dictionary = CrewDefs.WEAPONS[k]
		var kind: String = k
		var b := PersonCard.card_button("+ %s %s" % [def["name"], HudStyle.money(def["price"])],
			"Power %d in violent jobs. Each person carries one; the best are used." % int(def["power"]),
			func(): _after(CrewSystem.buy_weapon(me, crew, kind)))
		b.disabled = me.cash < def["price"]
		w_line.add_child(b)
	box.add_child(w_line)

	var v_line := HBoxContainer.new()
	v_line.add_theme_constant_override("separation", 6)
	var vl := HudBrass.value(14)
	vl.text = "Vehicles: %s" % _list(crew.vehicles, CrewDefs.VEHICLES)
	vl.custom_minimum_size.x = 420
	v_line.add_child(vl)
	for k in CrewDefs.VEHICLES:
		var def: Dictionary = CrewDefs.VEHICLES[k]
		var kind: String = k
		var bonus := []
		for a in def["bonus"]:
			bonus.append("%s +%d%%" % [a, int(def["bonus"][a] * 100)])
		var b := PersonCard.card_button("+ %s %s" % [def["name"], HudStyle.money(def["price"])],
			"+1 action a week (one car per two people counts). Reach: extort up to %d block%s from your turf.\nBonus: %s" % [def["reach"], "" if def["reach"] == 1 else "s", ", ".join(bonus)],
			func(): _after(CrewSystem.buy_vehicle(me, crew, kind)))
		b.disabled = me.cash < def["price"]
		v_line.add_child(b)
	box.add_child(v_line)

	var t_line := HBoxContainer.new()
	t_line.add_theme_constant_override("separation", 6)
	var tl := HudBrass.value(14)
	var cap := crew.headcount() * CrewDefs.THUGS_PER_HEAD
	tl.text = "Thugs this week: %d / %d" % [crew.thugs, cap]
	tl.custom_minimum_size.x = 420
	t_line.add_child(tl)
	var hire := PersonCard.card_button("+ Hire a thug %s" % HudStyle.money(CrewDefs.THUG_COST),
		"Hired muscle for this week only: +1 action, a little strength. Never as good as your own men, and the more you use them the more talk there is.",
		func(): _after(CrewSystem.hire_thugs(me, crew, 1)))
	hire.disabled = crew.thugs >= cap or me.cash < CrewDefs.THUG_COST
	t_line.add_child(hire)
	box.add_child(t_line)
	return box


static func _list(have: Dictionary, defs: Dictionary) -> String:
	var parts := []
	for k in have:
		if have[k] > 0:
			parts.append("%d %s" % [have[k], defs[k]["name"].to_lower()])
	return ", ".join(parts) if not parts.is_empty() else "none"


# ---------------------------------------------------------------- recruits

func _build_recruits(me: GangData) -> void:
	_clear(recruits_page)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var info := HudBrass.value(14)
	info.add_theme_color_override("font_color", HudBrass.PARCH_INK)
	info.text = "%d of up to %d looking for work (more, and better, as your influence grows; new faces every week, some drift off).\nSigning on costs %s, then their weekly wage." % [
		me.recruit_pool.size(), CrewSystem.pool_capacity(me), HudStyle.money(CrewDefs.HIRE_COST)]
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(info)
	var into := HudBrass.caption("Hire into")
	into.add_theme_color_override("font_color", HudBrass.PARCH_MUTED)
	into.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(into)
	var pick := OptionButton.new()
	pick.focus_mode = Control.FOCUS_NONE
	for c in me.crews:
		pick.add_item(c.display_name())
	_hire_crew_idx = clampi(_hire_crew_idx, 0, me.crews.size() - 1)
	pick.selected = _hire_crew_idx
	pick.item_selected.connect(func(i): _hire_crew_idx = i)
	head.add_child(pick)
	recruits_page.add_child(head)

	var cards := HFlowContainer.new()
	cards.add_theme_constant_override("h_separation", 10)
	cards.add_theme_constant_override("v_separation", 10)
	var pool := me.recruit_pool.duplicate()
	for i in pool.size():
		var r: Dictionary = pool[i]
		var p: Person = GameState.population.get_person(r["person_id"])
		var hood := GameState.population.district_of(p.home_block_id)
		var card := PersonCard.new(p, r["wage"], false, "lives in %s" % (PopulationDefs.district_name(hood) if hood != "" else "block " + p.home_block_id))
		var pid: int = r["person_id"]
		var b := PersonCard.card_button("Hire  %s" % HudStyle.money(CrewDefs.HIRE_COST), "Sign him on. He can act this week.",
			func(): _after(_hire(me, pid)))
		b.disabled = me.cash < CrewDefs.HIRE_COST
		card.actions.add_child(b)
		cards.add_child(card)
	recruits_page.add_child(cards)


func _hire(me: GangData, person_id: int) -> String:
	for i in me.recruit_pool.size():
		if me.recruit_pool[i]["person_id"] == person_id:
			return CrewSystem.hire(me, i, me.crews[clampi(_hire_crew_idx, 0, me.crews.size() - 1)])
	return "They've moved on."
