extends Control
class_name EndingScreen
## The end of the game: how the outfit fell and what it came to, on a sheet of
## paper on the desk, with a new game one press away.
##   present()     read GangData.downfall and show it

signal new_game

const DESK := preload("res://scripts/ui/desk_wood.gdshader")
const WIDTH := 860.0

var _sheet: VBoxContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var desk := ColorRect.new()
	desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wood := ShaderMaterial.new()
	wood.shader = DESK
	desk.material = wood
	desk.resized.connect(func(): wood.set_shader_parameter("rect_size", desk.size))
	add_child(desk)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", Deco.box(Deco.PAPER, Deco.BRASS, 3, 8, 44))
	middle.add_child(paper)
	_sheet = Deco.vbox(20)
	_sheet.custom_minimum_size.x = WIDTH
	paper.add_child(_sheet)


## What finished the player: [headline, what happened].
static func story(me: GangData) -> Array:
	match me.downfall:
		"rivals":
			var by := GameState.get_gang(me.downfall_by)
			return ["Driven out", "%s took the last place you had. With nowhere to collect from, nobody pays you any more, and your men have found other work." % (by.display_name if by != null else "A rival gang")]
		"raided":
			return ["Closed down", "The police have padlocked the last place you had. With nowhere to collect from, nobody pays you any more, and your men have found other work."]
	return ["Taken in", "The police came for %s with a warrant and a full wagon. The city had seen too much blood and read about it every Sunday. Nobody was left who could be paid to look away." % me.boss_name]


func present() -> void:
	var me := GameState.get_player()
	var told := story(me)
	Deco.clear(_sheet)
	var top := Deco.hbox(30)
	top.add_child(Deco.Picture.new(Deco.boss_face(), "portrait", 220.0, 8.0))
	var words := Deco.vbox(10)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(Deco.label(told[0], 64, Deco.RED_INK, Deco.title()))
	words.add_child(Deco.label(told[1], 26, Deco.DARK, null, true))
	top.add_child(words)
	_sheet.add_child(top)
	var weeks := GameState.current_turn
	for row in [["Lasted", "%d week%s" % [weeks, "" if weeks == 1 else "s"]], ["Left in the safe", HudStyle.money(me.cash)],
			["Men in the cells", str(me.in_custody.size())]]:
		var line := Deco.hbox(0)
		line.add_child(Deco.label(row[0], 26, Deco.FADED))
		line.add_child(Deco.spacer())
		line.add_child(Deco.label(row[1], 26, Deco.DARK, Deco.bold()))
		_sheet.add_child(line)
	var buttons := Deco.hbox(16)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_child(Deco.big("Start a new game", func(): new_game.emit()))
	buttons.add_child(Deco.big("Quit", func(): get_tree().quit(), "", true))
	_sheet.add_child(buttons)
	visible = true
