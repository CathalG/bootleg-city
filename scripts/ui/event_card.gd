extends PanelContainer
class_name EventCard
## The title of the scene the week is showing, over the top of the map: what is
## happening and where, in the colour of its kind, then how it ended.
##   show_scene(result, place)   as the camera sets off
##   finish()                    once the deed is done: the ending is stamped on
##   clear()

const SIGNS := {"extort": "Collecting", "intimidate": "A friendly warning", "assault": "A beating", "trash": "Smashing the place up", "torch": "Fire!",
		"raid": "Hold-up", "kill": "A killing", "attack": "Shoot-out", "siege": "They're hitting us!", "squeeze": "Moving in on us", "scout": "Watching",
		"fortify": "Digging in", "patrol": "On patrol", "donate": "Good works", "bribe": "An envelope", "open_business": "Under new management",
		"open_racket": "The back room", "event": "Somebody wants a word", "upgrade": "Moving up", "arrested": "Pinched!", "raided": "Police raid!", "indicted": "Indicted",
		"takeover": "Taking the place over", "neglect": "Word from the back room"}
const INKS := {"extort": Color("#7a5a1e"), "intimidate": Color("#8a4b12"), "assault": Color("#8d2f1b"), "trash": Color("#3f5b66"), "torch": Color("#b4400f"),
		"raid": Color("#6b3a5e"), "takeover": Color("#7a3a1e"), "neglect": Color("#55503f"), "kill": Color("#5a1216"), "attack": Color("#96301c"), "siege": Color("#96301c"), "squeeze": Color("#96301c"),
		"arrested": Color("#1f3f74"), "raided": Color("#1f3f74"), "indicted": Color("#1f3f74")}
const QUIET_INK := Color("#2f5b44")
## How it ended: outcome -> [words, whether that's good for you]. Rivals' and police scenes have their own.
const ENDS := {"done": ["Done", true], "failed": ["Failed", false], "took": ["Taken", true], "destroyed": ["Destroyed", true], "paid": ["Paid up", true],
		"gave_in": ["Gave in", true], "refused": ["Refused", false], "called_off": ["Called off", false], "own_kept": ["Took it quietly", true],
		"own_lost": ["Lost them", false], "guarded": ["Seen off", false],
		"signed": ["Signed over", true], "police": ["Police came", false], "rivals": ["Rivals inside", false], "neighbours": ["Chased off", false],
		"empty": ["Empty till", false], "slipping": ["Slipping", false], "fading": ["Drying up", false]}
const AGAINST := {"siege/took": ["Lost", false], "siege/failed": ["Held them off", true], "squeeze/done": ["Lost", false], "arrested": ["Taken away", false],
		"raided": ["Closed down", false], "indicted": ["Charged", false]}

var _end: Label
var _stamp := []


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func kind_of(result: Dictionary) -> String:
	var action: String = result.get("action", "")
	return result.get("outcome", "") if action == "police" else action


func show_scene(result: Dictionary, place: String) -> void:
	Deco.clear(self)
	var kind := kind_of(result)
	var bg: Color = INKS.get(kind, QUIET_INK)
	var look := Deco.box(bg, Deco.BRASS, 2, 6, 10)
	look.content_margin_left = 20
	look.content_margin_right = 22
	add_theme_stylebox_override("panel", look)
	var row := Deco.hbox(16)
	var words := Deco.vbox(0)
	words.add_child(Deco.label(SIGNS.get(kind, ActionCatalog.action_name(kind)), 34, Deco.INK, Deco.bold()))
	if place != "":
		words.add_child(Deco.label(place, 21, Color(Deco.INK, 0.85)))
	row.add_child(words)
	_end = Deco.label("", 28, Deco.INK, Deco.bold())
	_end.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_end.visible = false
	row.add_child(_end)
	add_child(row)
	var against := AGAINST.get(kind if result.get("action", "") == "police" else "%s/%s" % [kind, result.get("outcome", "")], []) as Array
	_stamp = against if not against.is_empty() else ENDS.get(result.get("outcome", ""), [])
	visible = true
	reset_size()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)


func finish() -> void:
	if _stamp.is_empty() or _end == null or _end.visible:
		return
	_end.text = _stamp[0].to_upper()
	_end.add_theme_color_override("font_color", Color("#b9e6a5") if _stamp[1] else Color("#ffc9a8"))
	_end.visible = true


func clear() -> void:
	visible = false
	_end = null
