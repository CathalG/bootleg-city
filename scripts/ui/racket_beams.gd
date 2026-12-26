extends RefCounted
class_name RacketBeams
## A shaft of light standing over every racket on the map, in its gang's
## colour, so rackets read as the seats of power and the shops that only pay
## protection stay in the background. The more a racket earns, the taller its
## beam; one your crews neglect (RacketCare) fades and flickers. A rival's racket is a secret until you've scouted it.
## Drawn as one quad each (racket_beam.gdshader moves the light on the GPU);
## re-recorded only when a racket changes, grows, or the zoom drifts.

const HEIGHT := Vector2(260.0, 620.0)   ## world px, for a racket earning INCOME.x .. INCOME.y a week
const INCOME := Vector2(50.0, 700.0)
const WIDTH := 130.0                    ## world px
const MIN_WIDTH := 30.0                 ## screen px, so a beam still shows on the whole-city view
const MIN_HEIGHT := 90.0                ## screen px, likewise
const RISE := 1.2                       ## seconds for a new racket's beam to climb
const POOL := 0.8                       ## strength of the light on the ground round it

var material: ShaderMaterial
var beams: Array = []                   ## {key, block, slot, color, height, strength, grown}

var _seen: CityGrid = null


func _init() -> void:
	material = ShaderMaterial.new()
	material.shader = preload("res://scripts/ui/racket_beam.gdshader")


## Whether the player knows of the racket in b (their own, or scouted).
static func shows(b: Business) -> bool:
	return b.racket_id != "" and b.status == Business.Status.FRONT \
			and (b.is_controlled_by("player") or b.is_scouted_by("player", GameState.current_turn))


## Beam height in world px for a racket's weekly takings.
static func height_for(income: int) -> float:
	return lerpf(HEIGHT.x, HEIGHT.y, sqrt(clampf(inverse_lerp(INCOME.x, INCOME.y, income), 0.0, 1.0)))


## Look for rackets again. One that wasn't there before climbs from the
## ground, unless the city itself is new.
func update(grid: CityGrid) -> void:
	var was := {}
	for beam: Dictionary in beams:
		was[beam["key"]] = beam["grown"]
	var fresh := grid != _seen
	_seen = grid
	beams.clear()
	for block: Block in grid.blocks.values():
		for i in block.businesses.size():
			var b: Business = block.businesses[i]
			if not shows(b):
				continue
			var key := "%s/%d/%s/%s" % [block.block_id, i, b.owner_gang_id, b.racket_id]
			beams.append({"key": key, "block": block, "slot": i, "color": IsoCityView.gang_color(b.owner_gang_id),
				"strength": RacketCare.grip(b),
				"height": height_for(RacketDefs.weekly_income(b, block, grid)),
				"grown": 1.0 if fresh else was.get(key, 0.0)})


## Climb. Returns true while a beam is still growing.
func step(delta: float) -> bool:
	var moving := false
	for beam: Dictionary in beams:
		if beam["grown"] < 1.0:
			beam["grown"] = minf(1.0, beam["grown"] + delta / RISE)
			moving = true
	return moving


## The pools of light on the ground, under the buildings.
func draw_pools(canvas: CanvasItem, view: IsoCityView, glow: Texture2D) -> void:
	for beam: Dictionary in beams:
		var c := view.lot_centre_units(beam["block"], beam["slot"])
		var at := IsoCityView.world(c.x, c.y)
		var r := Vector2(IsoCityView.UNIT_W, IsoCityView.UNIT_H) * 1.25
		canvas.draw_texture_rect(glow, Rect2(at - r, r * 2.0), false, Color(beam["color"].lightened(0.35), POOL * beam["grown"] * beam["strength"]))


func draw(canvas: CanvasItem, view: IsoCityView) -> void:
	var wide := maxf(WIDTH, MIN_WIDTH / view.zoom)
	for beam: Dictionary in beams:
		var c := view.lot_centre_units(beam["block"], beam["slot"])
		var foot := IsoCityView.world(c.x, c.y)
		var roof := foot.y - view.lot_top(beam["block"], beam["slot"]).y
		var full := roof + maxf(beam["height"], MIN_HEIGHT / view.zoom)
		var tall: float = full * ease(beam["grown"], 0.4)
		## The shader reads the strength back as the colour's brightest channel.
		var hue: Color = beam["color"]
		var s: float = lerpf(0.15, 1.0, beam["strength"]) / maxf(hue.r, maxf(hue.g, hue.b))
		var col := Color(hue.r * s, hue.g * s, hue.b * s, clampf(roof / full, 0.02, 0.9))
		var x := Vector2(wide * 0.5, 0)
		var up := Vector2(0, -tall)
		canvas.draw_primitive(PackedVector2Array([foot - x, foot + x, foot + x + up, foot - x + up]),
				PackedColorArray([col, col, col, col]),
				PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), null)
