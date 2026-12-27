extends Control
class_name IsoCityView
## The city drawn in isometric. Reads the same CityGrid / Block / Business data
## as the old flat BlockView grid and never changes it: main.gd asks it what is
## under the mouse (pick) and tells it what to highlight.
##
## Layout: each block is 3x3 lots (8 businesses round the edge, the centre
## reserved for a racket), ringed by a pavement and a street on every side,
## streets meeting at junctions. Positions are in "units" (one lot wide):
## street line k starts at _ls[k] and is _lw[k] wide (avenues wide, side streets
## narrow); block i starts where street i ends. Streets fill the gaps, including a
## street round the outside of the city.
##
## Controls handled here: mouse wheel zooms, middle-drag or WASD/arrow keys pan,
## Home refits the whole city, M cycles the mood (time of day and weather).
## Left/right click and drag stay with main.gd.

const UNIT_W := 128.0              ## width of one lot diamond at zoom 1
const UNIT_H := 64.0
const WALK := 0.16                 ## pavement round each block, in lots
const RING := [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1),
	Vector2i(2, 2), Vector2i(1, 2), Vector2i(0, 2), Vector2i(0, 1),
]
const ART := "res://assets/art/sprites/"
## Building art for each business type (Business.EconType key name).
const ECON_ART := {
	"CAFE": "sheet-03/cafe", "CONVENIENCE_STORE": "sheet-03/grocery", "RESTAURANT": "sheet-03/restaurant",
	"BAR": "sheet-03/bar", "POOL_HALL": "sheet-03/pool-hall", "DELI": "sheet-03/deli", "NIGHTCLUB": "sheet-03/nightclub",
	"CAR_WASH": "sheet-04/car-wash", "BARBERSHOP": "sheet-04/barbershop", "SALON": "sheet-04/beauty-salon",
	"NAIL_TATTOO": "sheet-04/tattoo-parlour", "GYM": "sheet-04/boxing-gym", "AUTO_BODY": "sheet-04/auto-repair",
	"CONTRACTOR": "sheet-05/builders-yard", "WASTE_HAULING": "sheet-05/waste-depot",
	"REAL_ESTATE_AGENCY": "sheet-05/real-estate-office", "WHOLESALE_SUPPLIER": "sheet-05/wholesale-warehouse",
	"VENDING_SUPPLIER": "sheet-05/vending-supplier", "HOLDING_COMPANY": "sheet-05/holding-tower",
	"PROPERTY_INVESTMENTS": "sheet-05/property-investments", "FINANCIAL_SERVICES": "sheet-05/financial-services",
	"OFFICE": "sheet-06/gang-hq-social-club",
	"WAREHOUSE": "landmarks/dock-warehouse-1",
	"CHURCH": "landmarks/church", "FACTORY": "landmarks/factory", "DOCK_SHED": "landmarks/pier-warehouse",
	"POLICE_STATION": "police/station",
}
## Business types with more than one look: each building picks one by its id.
const ECON_VARIANTS := {
	"WAREHOUSE": ["landmarks/dock-warehouse-1", "landmarks/dock-warehouse-2", "landmarks/dock-warehouse-3"],
}
## Big buildings painted in code (CityPlaceholders) until their PNG exists.
const BIG_STANDINS := ["landmarks/church", "landmarks/factory", "landmarks/pier-warehouse"]
const MOTOR_W := 2.6                ## the street under the elevated motorway
const MOTOR_H := 96.0               ## world px from the street to the motorway's road surface
## Homes vary: picked per lot from these.
const RESIDENCE_ART := [
	"sheet-06/tenement-washing-lines", "sheet-06/brownstone-pair", "sheet-06/rooming-house",
	"sheet-06/apartment-water-tower", "sheet-06/corner-flats-boarded", "sheet-06/small-house",
	"sheet-01/brownstone-row", "sheet-01/tenement-fire-escapes",
	"sheet-08/corner-shop-awnings", "sheet-08/walkup-stoop", "sheet-08/tenement-green-awning",
	"sheet-08/walkup-fire-escape", "sheet-08/ornate-shopfront", "sheet-08/corner-tobacco-water-tower",
]
const FALLBACK_ART := "sheet-01/tenement-fire-escapes"
## Terraced and semi-detached houses (Gemini, 2026-12-19): one family runs the
## length of a block's side so the street reads as a terrace; corner buildings
## (fronts on both faces, an L of yard behind) take the block's near corner,
## and their backs the far corner. Each has a <name>_back.png seen from its yard.
const ROW_HOUSES := ["terraces/terrace-stoops", "terraces/semi-dormers", "terraces/brownstone-row", "terraces/brownstone-shop"]
const CORNER_HOUSES := ["terraces/corner-shop", "terraces/corner-fire-escape", "terraces/corner-turret", "terraces/corner-awnings"]
const BACK_OF := {"terraces/brownstone-shop": "terraces/brownstone-row_back"}
const BACK_FRONT := {"terraces/brownstone-row_back": "terraces/brownstone-row"}
const TERRACE_SHARE := 0.6         ## share of block sides built as terraces (the rest stay detached)
const TERRACE_FILL := 0.98         ## a terrace's front fills its lot, so neighbours on a row touch
## Street furniture on paved-over streets.
## Period street trees of a northeastern city: London plane and American elm, with
## scraggly volunteers (bare-branched, standing in for ailanthus) on the poorer streets.
## (Bare, dead and near-black trees were taken out 2026-12-19 at Cathal's ask.)
const PLAZA_TREES := ["sheet-02/tree-plane", "sheet-07/tree-elm", "sheet-02/tree-elm", "vegetation/tree-oak-railed", "vegetation/tree-maple-grate"]
const PARKS := ["sheet-07/park-statue", "sheet-07/park-fountain", "sheet-07/park-bandstand"]
## Park trees: broad, leafy and kept (the parks are greener than the streets).
const PARK_TREES := ["sheet-07/tree-oak", "sheet-07/tree-lime", "sheet-07/tree-elm", "sheet-02/tree-plane", "sheet-02/tree-oak",
		"vegetation/tree-spruce", "vegetation/tree-birch", "vegetation/tree-maple-grate", "vegetation/shrub-spruce"]
const LAMP := "sheet-02/lamp-post"
const TRACK_OFFSET := 0.24          ## each tram track this far either side of an avenue's middle
## Overhead tram wires: a contact wire over each track, hung from span wires
## strung across the avenue between poles on both kerbs. Heights are world px
## at zoom 1; WIRE_H matches where the tram sprite's trolley shoe touches.
const WIRE_H := 48.0
const SPAN_H := 55.0                ## where the span wire meets the poles
const SPAN_SAG := 5.0               ## how far the span wire dips mid-avenue
const POLE_INSET := 0.22            ## poles stand this far in from the avenue's edge, by the kerb
const POLE_SPOTS := [0.3, 1.5, 2.7] ## along each block's side (avenue trees stand at 0.75 and 2.25)
const WIRE_PIECE := 0.5             ## contact wire drawn in pieces this long, so each sorts with what's near it
## The pole: a sprite of its own if there is one (PLACEHOLDERS.md), else the
## telephone pole. POLE_W is its width in lots; POLE_FOOT how far down the
## sprite its foot is; sized so the span meets it at the crossarm. The
## crossarm runs down-right on the sprite: mirrored, it runs down-left.
const POLE_ART := "tram/catenary-pole"
const POLE_FALLBACK := "sheet-01/telephone-pole"
const POLE_W := 0.184
const POLE_FOOT := 0.952
## The Gemini poles (sprites/tram/): a bracket arm on the far kerb's poles,
## reaching over the avenue, and plain posts on the near kerb. Drawn POLE_H
## tall, so the span wire meets them under the bracket's insulators.
const POLE_H := 70.0
const POLE_LOOKS := ["tram/catenary-pole", "tram/catenary-pole", "tram/catenary-pole-sign", "tram/catenary-pole", "tram/catenary-pole-wood"]
const POLE_BARE := "tram/catenary-pole-bare"
const STREET_TREES := ["vegetation/tree-young-guard", "vegetation/tree-maple-grate", "sheet-07/tree-elm", "vegetation/tree-young-guard", "sheet-07/tree-lime"]
const AVENUE_TREE := "sheet-02/tree-plane"  ## boulevards are planted with London planes, evenly
const ALLEY_STEPS := 5
const ALLEY_WALL := 0.6         ## how dark the foot of a wall facing into its block is
const ALLEY_SHADE := 0.42       ## how dark the ground between a block's buildings is (0 = none)
const TREE_TINT := Color(0.84, 0.86, 0.76)   ## city foliage: sooty and dusty, not park green
const PLAZA_BITS := ["sheet-07/bench", "sheet-07/planter-a", "sheet-07/lamp-double", "sheet-07/planter-b", "sheet-07/bench", "vegetation/hedge-railed"]
const YARD_BITS := ["sheet-07/bench", "sheet-07/hedge", "sheet-07/planter-a", "vegetation/flower-patch",
		"vegetation/topiary-urns", "vegetation/planter-bed", "vegetation/tree-shrubby"]
const BASE_DROP := 0.07
const BUILDING_SCALE := 0.86       ## buildings a little narrower than their lot, so pavement and street show            ## sprites' painted pavement sits slightly below the lot's bottom corner

const AVENUE_W := 1.9               ## main avenues: smooth asphalt with a centre line
const SIDE_W := 1.3                 ## side streets: granite setts
const ASPHALT := Color(0.26, 0.26, 0.27)
const SETTS := Color(0.47, 0.44, 0.40)
const KERB := Color(0.55, 0.53, 0.49)
const YARD := Color(0.27, 0.25, 0.22)
const ROAD_PAINT := Color(0.92, 0.85, 0.55, 0.55)
const JUNCTION := Color(0.17, 0.18, 0.19)
const ZEBRA := Color(0.88, 0.86, 0.80, 0.35)
const COBBLE := Color(0.56, 0.51, 0.45)
const GRASS := Color(0.30, 0.38, 0.22)
## Ground materials (assets/art/ground, made by tools/make_ground.py) and how many
## lots one copy of each texture covers. Textures live in (u, v) lot space.
const GROUND := "res://assets/art/ground/"
## Square materials repeat every this many lots; the road pieces (road, tram,
## setts, junction) are fitted to each street's width instead.
const GROUND_TILE := {"water": 2.5, "slabs": 0.6, "flags": 0.8, "plaza": 0.7, "grass": 1.0, "yard": 1.0, "cinder": 1.0,
		"road": 0.0, "tram": 0.0, "setts": 0.0, "junction": 0.0, "junction-plain": 0.0,
		"t-junction": 0.0, "corner": 0.0, "setts-cross": 0.0, "setts-corner": 0.0,
		"footpath-pv": 0.0, "footpath-pu": 0.0, "footpath-mv": 0.0, "footpath-mu": 0.0,
		"footpath-top": 0.0, "footpath-right": 0.0, "footpath-left": 0.0, "footpath-bottom": 0.0}
## Footpaths with a raised kerb along every open street (from the kerb sheet,
## tools/make_ground.py from_kerb_sheet): this wide on avenues and side streets, in lots.
const FOOT_AVENUE := 0.32
const FOOT_SIDE := 0.24
## Footpath strips repeat along the street every this many footpath-widths
## (the strip art is 0.96 or 0.48 of a sheet tile long and 0.3 of one wide).
const FOOT_PERIOD_NEAR := 3.2
const FOOT_PERIOD_FAR := 1.6
## Junction pieces from the second road sheet: kerbs at these fractions of the
## piece, and which way their streets leave (x = +u, y = +v) before turning.
const PIECE_KERB := Vector2(0.125, 0.929)
const PIECE_ARMS := {
	"t-junction": [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0)],
	"corner": [Vector2i(0, 1), Vector2i(1, 0)],
	"setts-corner": [Vector2i(-1, 0), Vector2i(0, 1)],
}
## Where the kerbs sit across the road and junction pieces (0..1 of the piece).
const ROAD_KERB := Vector2(0.069, 0.931)
## The two tram tracks' centres across the tram piece.
const TRAM_TRACKS := Vector2(0.203, 0.784)

const RACKET_PIN := 1.6            ## pin sizes beside a plain front's
const PAYING_PIN := 0.85
const TRIM := 2.6                  ## screen px of colour along a paying business's roof edge

signal view_moved   ## zoom or pan changed: what is under the mouse may have changed

var grid: CityGrid

# --- state main.gd sets before queue_redraw()
var selected_ids := {}             ## block_id -> true
var focus_block_id := ""           ## highlighted from a list entry
var focus_slot := -1
var hot_block_id := ""             ## block under the mouse
## Aiming a block-wide order (patrol, defend, donate...): only then do blocks
## get outlined. Otherwise picking a building highlights just that building.
var block_aim := false
var hot_slot := -1
var target_mode := false
var valid_slots := {}              ## block_id -> Array[int] (target mode only)
var marked_slots := {}             ## block_id -> Array[int] with queued orders
var marked_blocks := {}            ## block_id -> true (block-level order queued)

# --- camera
## Screen space covered by the HUD (top bar, bottom bar, open drawer):
## fitting, the toast, the F3 readout and the building card stay clear of it.
var hud_top := 0.0
var hud_bottom := 0.0
var hud_right := 0.0
## Draw a fixed planner page (paper and pencilled grid) behind the city
## instead of the mood's sky colour: the map reads as drawn in a planner.
var planner_page := false
var zoom := 0.5
var pan := Vector2.ZERO            ## screen position of world origin
var _panning := false
var map_buttons := true            ## draw the cycle and mute buttons on the map (the game screen has them in its menu)
var show_turf := true:             ## the painted territory; map overlays with their own colours turn it off
	set(v):
		show_turf = v
		if _wash_layer != null:
			_wash_layer.visible = v
			_edges_layer.visible = v
			_pools_layer.visible = v
			_beams_layer.visible = v
## How a business that only pays you is marked: a line of its gang's colour
## along the top edge of its roof, or (false) a round button over it.
var paying_trim := true
var block_tint := {}               ## block_id -> Color painted over the block (map overlays)
var _glide: Tween
var _fitted := false

# --- building card (click a building to inspect it)
var inspect_block: Block = null
var inspect_slot := -1
var _card: PanelContainer
var _card_text: RichTextLabel
var _card_size := Vector2.ZERO

var _tex := {}                     ## art name -> Texture2D
var _img := {}                     ## art name -> Image (hit testing)
var _sil := {}                     ## art name -> white silhouette Texture2D
var _plot := {}                    ## art name -> plot corners, for art whose plot is not a square lot
var _font: Font

# --- street network: not every gap between blocks is a street. Some are closed
## and paved over, joining two blocks, which gives longer unbroken runs.
## Key Vector3i(axis, line, seg): axis 0 = street running along u on line v = line,
## axis 1 = along v on line u = line; seg = which block it passes.
var _closed := {}
var _built_over := {}              ## closed streets a building stands on (no square, no props)
var _closed_for: CityGrid = null
## Street line k (same for u and v) starts at _ls[k] and is _lw[k] wide; block i starts at _ls[i] + _lw[i].
var _ls := PackedFloat32Array()
var _lw := PackedFloat32Array()
var _band_centre := PackedFloat32Array()   ## u+v at the middle of each block diagonal
var _lines_for: CityGrid = null

# --- mood and weather (see CityMood): eased from _mood_from to _mood_to
var mood_name := "Clear day"
var mood := CityMood.get_preset("Clear day")
var _mood_from := mood
var _mood_to := mood
var _mood_t := 1.0
var _mood_ease := 1.5               ## seconds the current fade takes

# --- the day and weather cycle: each mood eases in over CYCLE_EASE seconds and
# holds for CYCLE_HOLD, then the next one in the day comes. Off: clear day, no cycle.
const CYCLE_EASE := 60.0
const CYCLE_HOLD := 60.0
## The day in four parts; each picks one of its moods (weighted) when it comes round.
const CYCLE_DAY := [
	[["Morning fog", 0.6], ["Clear day", 0.4]],
	[["Clear day", 0.65], ["Overcast", 0.35]],
	[["Golden dusk", 1.0]],
	[["Night", 0.65], ["Rainy night", 0.35]],
]
signal cycle_changed(on: bool)
var cycle_on := true
var _cycle_part := 1                ## the game opens on a clear day
var _cycle_hold := 0.0
var _cycle_rng := RandomNumberGenerator.new()
var _mood_redraw := 0.0             ## time since a long fade last re-recorded the mood-tinted layers
var _cycle_button: Control
var _mute_button: Control
## Hour of the day the city is kept at while the week is watched, -1 when the
## cycle has it; time_flies while main.gd runs it on.
var held_hour := -1.0
var time_flies := false
var _toast := ""
var _toast_left := 0.0
var _lights := {}                  ## art name -> lit-window Texture2D (optional)
var _walk := {}                    ## "dl" / "ul" -> Array[Texture2D] walk frames
var _glow: Texture2D               ## soft round light for street lamps
var _atlas_pages := 0
var _ground_tex := {}              ## material name -> Texture2D (mipmapped, repeats)
var _weather: ColorRect
var _perf: Label
var _perf_frames := 0
var _perf_time := 0.0
var _perf_worst := 0.0

# --- traffic: cars cruising the streets, purely for show (no game logic)
## Two sedan sprites cover all four directions: "front" faces down-left (+v),
## "rear" drives away up-right (-v); mirrored they do +u and -u.
## Coming towards the viewer any of these; going away only the black sedan has a rear view yet.
## Vehicles: one sprite per heading, sprites/vehicles/<kind>/<dir>.png. The kinds
## repeat in this list by how common they are on the street.
const VEHICLE_KINDS := ["sedan-black", "sedan-black", "sedan-black", "sedan-green", "sedan-green",
		"taxi", "taxi", "pickup", "truck", "police"]
const DIRS := ["s", "sw", "w", "nw", "n", "ne", "e", "se"]
const CAR_WIDTH := 0.46            ## width of a car seen corner-on (sw), in lots
const TRAM_WIDTH := 0.8
const CAR_SPEED := 0.95            ## cruising speed, lots per second (each car varies a little)
const TURN_SLOW := 0.55            ## share of cruising speed kept through a turn
const STOP_BACK := 0.22            ## cars stop this far short of the junction, behind the crossing
const GAP := 0.55                  ## cars keep this far behind the one ahead
var _car_tex := {}
var _cars: Array[Dictionary] = []  ## {axis: 0 = along u / 1 = along v, line, dir, t, speed, kind}
var traffic := true
const VISIT_ZOOM := Vector2(1.7, 2.25)   ## visit(): on arrival, and closed in (under the 1.35x that redraws the city)
const WALK_SPEED := 0.35           ## lots per second
const WALKER_HEIGHT := 24.0        ## px at zoom 1: about the roof of a 1920s sedan
var _walkers: Array[Dictionary] = []
var _walk_clock := 0.0
var citizens: CityCitizens         ## real citizens walking their day (scripts/ui/city_citizens.gd)
var motorway: CityMotorway         ## the elevated motorway and its traffic (scripts/ui/city_motorway.gd)
var harbour: CityHarbour           ## boats on the water behind the docks (scripts/ui/city_harbour.gd)
var outskirts: CityOutskirts       ## the dark city beyond the map's edge (scripts/ui/city_outskirts.gd)
var orders: OrderMap               ## the week's plan on the map: routes, icons, forts (scripts/ui/order_map.gd)
var gang: GangMap                   ## the player's people: a face over each (scripts/ui/gang_map.gd)
var stage: WatchStage              ## the week playing out on the streets (scripts/ui/watch_stage.gd)
var jolt := Vector2.ZERO           ## the city shaking from a blast, in screen px
var _routes_layer: Node2D          ## dotted order lines on the ground
var _shine_layer: Node2D           ## light from guns, added on top of the night (WatchStage.draw_shine)
var _routes_over: Node2D           ## the same, faint, over the buildings
var _dark_layer: Node2D            ## the darkness over the outskirts' ground, and black beyond
var _far_layer: Node2D             ## the far shore's buildings, behind everything else
## The city goes on past the map: OUT_RINGS rows of non-selectable blocks on
## each side (a far shore across the harbour), fading to black. The street
## grid's lines and cells carry on into them with negative or past-the-end
## indices (line_start / line_width); the depth bands are offset by OUT_RINGS
## so the blocks and traffic out there sort like the city's own.
const OUT_RINGS := 3
const FADE_FROM := 0.3             ## lots past the city's edge where the dark starts
const HARBOUR_EDGE := -9.0         ## v where the dark starts across the water (beyond the channel)
var _harbour_layer: Node2D
var _harbour_shown := false
var _gang_looks := []              ## gangster walk sheets (6-frame walks); hoods use these when present
var _hover_citizen := {}           ## the citizen under the mouse, for the name label
var _hover_wait := 0.0
var _gap_movers := []              ## gap index -> [[depth, thing, kind 0 car / 1 walker / 2 prop], ...], rebuilt each frame
var _seen_last := Rect2()
var _gap_static := []              ## gap index -> the things in it that never move, near the screen, back to front
var _gap_signals := {}             ## gaps with a traffic light among them
var _static_all := []              ## every such thing: [gap, [depth, thing, kind], rect in world px to look for on screen]
var _static_for := []              ## what _static_all was built from
var _static_seen := Rect2()        ## the part of the map _gap_static covers
var _lights_were_on := false
var _prop_list := []
var _props_for: CityGrid = null

var _c: CanvasItem = self          ## the layer the draw helpers are drawing into
var _ground_layer: Node2D         ## world layers: drawn once in world space, the camera
var _marks_layer: Node2D          ## just moves and scales them (no redraw to pan or zoom)
var _bands_holder: Control        ## holds the depth bands below, created once the grid is known
var _band_layers: Array[Node2D] = []   ## static: buildings of one block diagonal (gx + gy) each
var _gap_layers: Array[Node2D] = []    ## moving: cars and walkers between two diagonals, redrawn per frame
var _gap_busy := {}                ## gap index -> true if it had movers last frame
var _band_mat: ShaderMaterial      ## applies the mood's light to the bands (city_band.gdshader)
var _grade_mat: ShaderMaterial     ## the mood's colour grade on the ground and traffic (city_grade.gdshader)
var _block_items := {}             ## block_id -> Node2D drawing that block's buildings (child of its band)
var _block_sig := {}               ## block_id -> hash of what its item was last drawn from
var _block_data := {}              ## block_id -> hash of its buildings alone (not hover or selection)
var _tail_layer: Node2D            ## props in front of the last diagonal
var _bands_for: CityGrid = null
var _wash_layer: Node2D            ## painted territory fill (TerritoryPaint): one quad, rebuilt only when control changes
var _turf := TerritoryPaint.new()
var _in_band := false              ## drawing into a band: colours are flagged for _band_mat
var _shadow_layer: Node2D         ## building shadows: faded by modulate, re-recorded only when they lengthen
var _lamp_layer: Node2D           ## pools of lamp light: faded by modulate
var _shade_sig := []               ## what the shadow and lamp layers were last drawn from
var _edges_layer: Node2D          ## territory border lines, over the buildings (same paint, edge mode)
var _beams := RacketBeams.new()    ## the light over every racket
var _pools_layer: Node2D          ## its glow on the ground, under the buildings
var _beams_layer: Node2D          ## the beams, over the buildings
var _ground_dirty := true          ## streets only change with mood, zoom or a new grid
var _screen_layer: Control         ## markers, toast, cursor badge: screen space, cheap
var _drawn_zoom := 0.0             ## zoom the world layers' line widths were drawn for
var _zoom_target := 0.5
var _zoom_anchor := Vector2.ZERO


static func gang_color(gang_id: String) -> Color:
	match gang_id:
		"player": return Color(0.25, 0.75, 1.0)
		"ai_0": return Color(1.0, 0.25, 0.3)
		"ai_1": return Color(0.3, 1.0, 0.45)
		"ai_2": return Color(0.9, 0.35, 1.0)
	return Color(0.6, 0.6, 0.6)


func _ready() -> void:
	_cycle_rng.randomize()
	clip_contents = true
	focus_mode = Control.FOCUS_CLICK
	_font = get_theme_default_font()
	var wanted: Array = ECON_ART.values() + RESIDENCE_ART + [FALLBACK_ART]
	for house: String in ROW_HOUSES + CORNER_HOUSES:
		wanted.append(house)
		wanted.append(BACK_OF.get(house, house + "_back"))
	_load_plots()
	for list: Array in ECON_VARIANTS.values():
		wanted.append_array(list)
	for art_name in wanted:
		if not BIG_STANDINS.has(art_name) or ResourceLoader.exists(ART + art_name + ".png"):
			_load_art(art_name)
	_build_big_standins()
	for art_name in PLAZA_TREES + PLAZA_BITS + PARKS + STREET_TREES + YARD_BITS + PARK_TREES:
		var prop_path: String = ART + art_name + ".png"
		if ResourceLoader.exists(prop_path):
			_tex[art_name] = _sprite(prop_path)
	for dir in ["dl", "ul"]:
		var frames: Array[Texture2D] = []
		for k in 4:
			var walk_path := "%speople/gangster-a_walk_%s_%d.png" % [ART, dir, k]
			if ResourceLoader.exists(walk_path):
				frames.append(_sprite(walk_path))
		_walk[dir] = frames
	for kind: String in VEHICLE_KINDS + ["tram"]:
		for d: String in DIRS + ["along-u", "along-v"]:
			var car_path := "%svehicles/%s/%s.png" % [ART, kind, d]
			if ResourceLoader.exists(car_path):
				_car_tex[kind + "/" + d] = _sprite(car_path)
	citizens = CityCitizens.new()
	citizens.view = self
	citizens._load_looks()           ## their sprite sheets go into the atlas with everything else
	for g in ["gangster-a", "gangster-b"]:
		var look := citizens.load_sheet(ART + "gangsters/%s-1-any.png" % g)
		if not look.is_empty():
			_gang_looks.append(look)
	citizens.add_gang_looks(_gang_looks)
	orders = OrderMap.new(self)
	if ResourceLoader.exists(ART + OrderMap.BAGS_ART + ".png"):
		_tex[OrderMap.BAGS_ART] = _sprite(ART + OrderMap.BAGS_ART + ".png")
	stage = WatchStage.new(self)
	_build_glow()
	_build_signal_sprites()
	_build_wire_sprites()
	_build_park_sprites()
	motorway = CityMotorway.new()
	motorway.view = self
	motorway.build_sprites()
	harbour = CityHarbour.new()
	harbour.view = self
	harbour.build_sprites()
	outskirts = CityOutskirts.new()
	outskirts.view = self
	for art_name: String in CityOutskirts.EXTRA_ART:
		_load_art(art_name)
	for art_name in [POLE_ART, POLE_FALLBACK]:
		if ResourceLoader.exists(ART + art_name + ".png"):
			_tex["pole"] = _sprite(ART + art_name + ".png")
			break
	for art_name in POLE_LOOKS + [POLE_BARE]:
		if not _tex.has(art_name) and ResourceLoader.exists(ART + art_name + ".png"):
			_tex[art_name] = _sprite(ART + art_name + ".png")
	_pack_atlas()
	_load_ground()
	_grade_mat = ShaderMaterial.new()
	_grade_mat.shader = preload("res://scripts/ui/city_grade.gdshader")
	_ground_layer = _make_layer(_draw_ground_layer)
	_ground_layer.material = _grade_mat
	# Ground textures repeat across the streets and are mipmapped, so stones
	# don't shimmer when zoomed out.
	_ground_layer.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_ground_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_harbour_layer = _make_layer(_draw_harbour_layer)    ## boats: over the water, under every building
	_harbour_layer.material = _grade_mat
	_harbour_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_shadow_layer = _make_layer(_draw_shadow_layer)
	_lamp_layer = _make_layer(_draw_lamp_layer)
	_lamp_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_wash_layer = _make_layer(_draw_wash_layer)
	_wash_layer.material = _turf.fill_mat
	_pools_layer = _make_layer(_draw_pools_layer)
	_marks_layer = _make_layer(_draw_marks_layer)
	_marks_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_routes_layer = _make_layer(func(): orders.draw_lines(_routes_layer, false))
	_band_mat = ShaderMaterial.new()
	_band_mat.shader = preload("res://scripts/ui/city_band.gdshader")
	_dark_layer = _make_layer(_draw_dark_layer)        ## over every ground layer, under every building
	_far_layer = _make_layer(_draw_far_layer)
	_far_layer.material = _band_mat
	_far_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bands_holder = Control.new()
	_bands_holder.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bands_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bands_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bands_holder)
	_edges_layer = _make_layer(_draw_edges_layer)
	_edges_layer.material = _turf.edge_mat
	_beams_layer = _make_layer(_draw_beams_layer)
	_beams_layer.material = _beams.material
	_routes_over = _make_layer(func(): orders.draw_lines(_routes_over, true))
	_shine_layer = _make_layer(func(): stage.draw_shine(_shine_layer))
	var adds := CanvasItemMaterial.new()
	adds.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_shine_layer.material = adds
	_screen_layer = _make_screen_layer(_draw_screen_layer)
	gang = GangMap.new(self)
	add_child(gang)
	_build_weather()
	_build_perf()
	resized.connect(_on_resized)
	_build_card()
	add_child(CityAudio.new())   ## zoom-layered city sound (scripts/ui/city_audio.gd)


## Plot corners of the terraced houses (assets/art/tools/cut_terraces.py):
## art name -> {"bottom": [x, y], "left": px, "right": px} in sprite px.
func _load_plots() -> void:
	var f := FileAccess.open(ART + "terraces/plots.json", FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		for k: String in data:
			_plot["terraces/" + k] = data[k]


## Big buildings with no PNG yet are painted in code (CityPlaceholders), with
## their silhouette and lit windows, into the atlas like any other sprite.
func _build_big_standins() -> void:
	for art_name: String in BIG_STANDINS:
		if _tex.has(art_name):
			continue
		var pt: CityPlaceholders.Painter
		match art_name:
			"landmarks/church":
				pt = CityPlaceholders.church()
			"landmarks/factory":
				pt = CityPlaceholders.factory()
			_:
				pt = CityPlaceholders.dock_shed(3.0 + SIDE_W + 3.0, 3.0)
		_img[art_name] = pt.img.duplicate()
		_tex[art_name] = _sprite_from(pt.img)
		_sil[art_name] = _sprite_from(pt.sil)
		_lights[art_name] = _sprite_from(pt.lit)


## A building sprite, its hit-test image, outline silhouette and night lights.
func _load_art(art_name: String) -> void:
	if _tex.has(art_name):
		return
	var path: String = ART + art_name + ".png"
	if not ResourceLoader.exists(path):
		push_warning("Missing art: " + art_name)
		return
	var tex: Texture2D = load(path)
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	_tex[art_name] = _sprite(path)
	_img[art_name] = img
	var dir := art_name.get_base_dir()
	var file := art_name.get_file()
	var sil_path := "%s%s/outline/%s.png" % [ART, dir, file]
	if ResourceLoader.exists(sil_path):
		_sil[art_name] = _sprite(sil_path)
	var lit_path := "%s%s/lights/%s.png" % [ART, dir, file]
	if ResourceLoader.exists(lit_path):
		_lights[art_name] = _sprite(lit_path)


## A sprite with mipmaps: the art is painted large and mostly shown small, and
## without mipmaps the GPU reads every full-size pixel (slow, and it shimmers).
func _mip(path: String) -> Texture2D:
	var img: Image = (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Every sprite (buildings, outlines, lit windows, props, cars, walkers) is
## packed into a few big atlas pages. The GPU can then draw a whole layer of
## the city in a handful of batches: with one texture per sprite it was
## thousands of draw calls a frame, which is what chokes integrated graphics.
## _sprite() hands out an AtlasTexture now and _pack_atlas() fills it in.
const ATLAS_SIZE := 8192              ## every GPU that runs OpenGL 3.3 takes 8192 textures
const ATLAS_PAD := 16              ## clear pixels round each sprite, so mipmaps don't bleed into neighbours
var _atlas_pending := []           ## [AtlasTexture, Image]


func _sprite(path: String) -> Texture2D:
	var img: Image = (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	return _sprite_from(img)


func _sprite_from(img: Image) -> Texture2D:
	img.clear_mipmaps()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var t := AtlasTexture.new()
	t.region = Rect2(0, 0, img.get_width(), img.get_height())
	_atlas_pending.append([t, img])
	return t


## Shelf-pack the pending sprites, tallest first, onto ATLAS_SIZE-wide pages.
func _pack_atlas() -> void:
	var todo := _atlas_pending.duplicate()
	_atlas_pending.clear()
	todo.sort_custom(func(a, b): return a[1].get_height() > b[1].get_height())
	while not todo.is_empty():
		var placed := []
		var x := ATLAS_PAD
		var y := ATLAS_PAD
		var shelf := 0
		var rest := []
		for e in todo:
			var img: Image = e[1]
			var w := img.get_width()
			var h := img.get_height()
			if x + w + ATLAS_PAD > ATLAS_SIZE:
				x = ATLAS_PAD
				y += shelf + ATLAS_PAD
				shelf = 0
			if y + h + ATLAS_PAD > ATLAS_SIZE or w + ATLAS_PAD * 2 > ATLAS_SIZE:
				rest.append(e)
				continue
			placed.append([e, Vector2i(x, y)])
			x += w + ATLAS_PAD
			shelf = maxi(shelf, h)
		if placed.is_empty():
			push_warning("Sprite too big for the atlas")
			break
		var used := mini(ATLAS_SIZE, (y + shelf + ATLAS_PAD + 63) / 64 * 64)
		var page := Image.create(ATLAS_SIZE, used, false, Image.FORMAT_RGBA8)
		for p in placed:
			var img: Image = p[0][1]
			page.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), p[1])
		page.generate_mipmaps()
		var tex := ImageTexture.create_from_image(page)
		for p in placed:
			var t: AtlasTexture = p[0][0]
			t.atlas = tex
			t.region = Rect2(Vector2(p[1]), t.region.size)
		_atlas_pages += 1
		todo = rest


## Street, pavement and yard textures, rebuilt with mipmaps so they repeat cleanly.
func _load_ground() -> void:
	for mat: String in GROUND_TILE:
		var path := GROUND + mat + ".png"
		if not ResourceLoader.exists(path):
			continue
		var img: Image = (load(path) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		_ground_tex[mat] = ImageTexture.create_from_image(img)


## Ground and shadows are thousands of small quads. Drawn one by one each is
## its own GPU draw call, so they are collected here per (pass, texture) and
## sent as one triangle list each: a dozen draw calls instead of a thousand.
## _pass orders the lists (later passes paint over earlier ones).
var _pass := 0
var _batch := {}                   ## "pass|material" -> [points, colours, uvs, texture]


func _quad_add(mat: String, tex: Texture2D, pts: PackedVector2Array, cols: PackedColorArray, uvs: PackedVector2Array) -> void:
	var key := "%03d|%s" % [_pass, mat]
	if not _batch.has(key):
		_batch[key] = [PackedVector2Array(), PackedColorArray(), PackedVector2Array(), tex]
	var b: Array = _batch[key]
	b[0].append_array(pts)
	b[1].append_array(cols)
	if uvs.is_empty():
		uvs = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	b[2].append_array(uvs)


func _batch_flush() -> void:
	var keys := _batch.keys()
	keys.sort()
	var item := _c.get_canvas_item()
	for key in keys:
		var b: Array = _batch[key]
		var pts: PackedVector2Array = b[0]
		var idx := PackedInt32Array()
		idx.resize(pts.size() / 4 * 6)
		var j := 0
		for q in range(0, pts.size(), 4):
			idx[j] = q
			idx[j + 1] = q + 1
			idx[j + 2] = q + 2
			idx[j + 3] = q
			idx[j + 4] = q + 2
			idx[j + 5] = q + 3
			j += 6
		var tex: Texture2D = b[3]
		RenderingServer.canvas_item_add_triangle_array(item, idx, pts, b[1], b[2], PackedInt32Array(), PackedFloat32Array(),
				tex.get_rid() if tex != null else RID())
	_batch.clear()
	_pass = 0


func _cols4(c: Color) -> PackedColorArray:
	return PackedColorArray([c, c, c, c])


## A (u, v) rectangle painted with a ground material. across = true lays the
## texture turned a quarter, for streets running along u. Falls back to a flat colour.
func _paint(u: float, v: float, w: float, h: float, mat: String, fallback: Color, across := false, tint := Color.WHITE) -> void:
	var pts := _diamond(u, v, w, h)
	var tex: Texture2D = _ground_tex.get(mat)
	if tex == null:
		_quad_add("flat", null, pts, _cols4(fallback), PackedVector2Array())
		return
	var t: float = GROUND_TILE[mat]
	var uvs := PackedVector2Array()
	for c: Vector2 in [Vector2(u, v), Vector2(u + w, v), Vector2(u + w, v + h), Vector2(u, v + h)]:
		uvs.append((Vector2(c.y, c.x) if across else c) / t)
	_quad_add(mat, tex, pts, _cols4(tint), uvs)


## One stretch of street painted with a road piece. The street runs along v
## (along_v) or u; across it, the piece's x goes from tx0 at line a to tx1 at
## line b; along it, the piece repeats every period lots. feather fades both
## long edges out over that many lots (for overlays such as tram tracks).
func _strip(along_v: bool, a: float, b: float, t0: float, t1: float, mat: String, tx0: float, tx1: float,
		period: float, feather := 0.0) -> void:
	var tex: Texture2D = _ground_tex.get(mat)
	if tex == null or t1 <= t0:
		return
	var cuts := [a, b] if feather <= 0.0 else [a, a + feather, b - feather, b]
	var alpha := [1.0, 1.0] if feather <= 0.0 else [0.0, 1.0, 1.0, 0.0]
	for i in range(cuts.size() - 1):
		var c0: float = cuts[i]
		var c1: float = cuts[i + 1]
		var x0: float = lerpf(tx0, tx1, (c0 - a) / (b - a))
		var x1: float = lerpf(tx0, tx1, (c1 - a) / (b - a))
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		for corner in [[c0, t0, x0, alpha[i]], [c1, t0, x1, alpha[i + 1]], [c1, t1, x1, alpha[i + 1]], [c0, t1, x0, alpha[i]]]:
			var across: float = corner[0]
			var along: float = corner[1]
			pts.append(world(across, along) if along_v else world(along, across))
			uvs.append(Vector2(corner[2], along / period))
			cols.append(Color(1, 1, 1, corner[3]))
		_quad_add(mat, tex, pts, cols, uvs)


## Granite setts on a street on line k between t0 and t1, laid at one size
## whatever the street's width: the texture (one side street wide, a gutter
## down its middle) repeats across a wider street, centred, so a wide street
## (under the motorway) gets more setts, not bigger ones, and its gutters fall
## at the kerbs and the middle.
func _setts(along_v: bool, a: float, w: float, t0: float, t1: float) -> void:
	var n := w / SIDE_W
	_strip(along_v, a + 0.03, a + w - 0.03, t0, t1, "setts", 0.5 - n * 0.5, 0.5 + n * 0.5, SIDE_W, 0.03)


## A whole texture laid once over a (u, v) rectangle, turned rot quarter turns.
func _quad(u: float, v: float, w: float, h: float, mat: String, rot := 0) -> void:
	var tex: Texture2D = _ground_tex.get(mat)
	if tex == null:
		return
	var uvs := PackedVector2Array()
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var p := c - Vector2(0.5, 0.5)
		for k in rot:
			p = Vector2(p.y, -p.x)     ## world turned back to the piece's own frame
		uvs.append(p + Vector2(0.5, 0.5))
	_quad_add(mat, tex, _diamond(u, v, w, h), _cols4(Color.WHITE), uvs)


## The streets leaving junction (ju, jv), as unit steps.
func _arm_set(ju: int, jv: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if road_open(0, jv, ju):
		out.append(Vector2i(1, 0))
	if road_open(0, jv, ju - 1):
		out.append(Vector2i(-1, 0))
	if road_open(1, ju, jv):
		out.append(Vector2i(0, 1))
	if road_open(1, ju, jv - 1):
		out.append(Vector2i(0, -1))
	return out


## How many quarter turns make piece's streets match these arms, or -1.
func _turns_for(piece: String, arms: Array[Vector2i]) -> int:
	var base: Array = PIECE_ARMS[piece]
	if base.size() != arms.size():
		return -1
	for k in 4:
		var ok := true
		for a: Vector2i in base:
			var d := a
			for i in k:
				d = Vector2i(-d.y, d.x)
			if not arms.has(d):
				ok = false
				break
		if ok:
			return k
	return -1


## A second-sheet junction piece fitted to the junction's kerbs, turned to fit.
func _piece(ju: int, jv: int, mat: String, rot: int) -> void:
	var span := PIECE_KERB.y - PIECE_KERB.x
	var wu := line_width(ju) / span
	var wv := line_width(jv) / span
	_quad(line_start(ju) - PIECE_KERB.x * wu, line_start(jv) - PIECE_KERB.x * wv, wu, wv, mat, rot)


## A junction piece fitted so its corner kerbs meet the four streets' kerbs.
func _junction(ju: int, jv: int, mat: String) -> void:
	var tex: Texture2D = _ground_tex.get(mat)
	if tex == null:
		return
	var span := ROAD_KERB.y - ROAD_KERB.x
	var wu := line_width(ju) / span
	var wv := line_width(jv) / span
	var u0 := line_start(ju) - ROAD_KERB.x * wu
	var v0 := line_start(jv) - ROAD_KERB.x * wv
	var pts := _diamond(u0, v0, wu, wv)
	_quad_add(mat, tex, pts, _cols4(Color.WHITE), PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]))


## World layers are Node2Ds: a Control layer is culled by its own rectangle,
## which the camera moves off screen when zoomed right in (the city went black).
func _make_layer(painter: Callable, parent: Node = self) -> Node2D:
	var layer := Node2D.new()
	layer.draw.connect(painter)
	parent.add_child(layer)
	return layer


## Screen-space layer (markers, toast): a plain full-size Control.
func _make_screen_layer(painter: Callable) -> Control:
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.draw.connect(painter)
	add_child(layer)
	return layer


## Buildings are split into one static layer per block diagonal (gx + gy), with
## a moving layer in each gap, so a car or walker is drawn behind the buildings
## in front of it and over the ones behind it, while only the small moving
## layers redraw each frame. Gap i sits just before band i.
func _ensure_bands() -> void:
	if grid == null:
		return
	if _band_layers.is_empty():
		var bands := band_count()
		for i in bands:
			_gap_layers.append(_make_layer(_draw_gap.bind(i), _bands_holder))
			_gap_layers[-1].material = _grade_mat
			_band_layers.append(_make_layer(_draw_band.bind(i), _bands_holder))
			_band_layers[i].material = _band_mat
		_tail_layer = _make_layer(_draw_tail, _bands_holder)
		_tail_layer.material = _band_mat
		_gap_layers.append(_make_layer(_draw_gap.bind(bands), _bands_holder))
		_gap_layers[-1].material = _grade_mat
		_apply_camera()
	if _bands_for == grid:
		return
	# One child per block under its diagonal's layer: off-screen blocks are
	# then skipped by the renderer, and a hover re-records only its block.
	_bands_for = grid
	for item: Node in _block_items.values():
		item.queue_free()
	_block_items.clear()
	_block_sig.clear()
	_block_data.clear()
	for block: Block in grid.blocks.values():
		var i := block.grid_x + block.grid_y + OUT_RINGS
		if i >= _band_layers.size():
			continue
		var item := _make_layer(_draw_block_item.bind(block), _band_layers[i])
		item.use_parent_material = true
		_block_items[block.block_id] = item
	outskirts.attach(_band_layers)
	_far_layer.queue_redraw()
	_dark_layer.queue_redraw()
	for layer in _band_layers:
		layer.queue_redraw()
	_tail_layer.queue_redraw()


## Which gap something standing at (u, v) is drawn in: after every block
## diagonal whose centre is behind it.
func _gap_of(at: Vector2) -> int:
	var s := at.x + at.y
	var k := 0
	while k < _band_centre.size() and _band_centre[k] < s:
		k += 1
	return clampi(k + OUT_RINGS, 0, _gap_layers.size() - 1)


## The gap for something on the streets (cars, people, signals) at (u, v): in
## front of every block it is on the +u or +v side of, behind the rest. With
## a block columns wholly at smaller u and b rows wholly at smaller v, that is
## gap a + b. (_gap_of, by diagonal centre, put people on a block's far
## footpath in front of its buildings for half the block's length.)
func _mover_gap(at: Vector2) -> int:
	return clampi(_line_index(at.x) + _line_index(at.y) + OUT_RINGS, 0, _gap_layers.size() - 1)


## Depth bands: one per block diagonal, the outskirts' included.
func band_count() -> int:
	var count := maxi(grid.width, grid.height)
	return 2 * (count + OUT_RINGS - 1) + OUT_RINGS + 1


## The last line at or before t (u or v, in lots): the index of the street
## line, or of the block cell just past it. Out past the city's edges the
## lines carry on, a side street every block.
func _line_index(t: float) -> int:
	if t < _ls[0]:
		return floori((t - _ls[0]) / (3.0 + SIDE_W))
	var last := _ls.size() - 1
	var beyond := _ls[last] + _lw[last] + 3.0
	if t >= beyond:
		return last + 1 + floori((t - beyond) / (3.0 + SIDE_W))
	var k := 0
	while k + 1 <= last and _ls[k + 1] <= t:
		k += 1
	return k


## Where street line k starts, in lots, for any k: inside the map it is the
## map's own line; outside, side streets carry on every 3 + SIDE_W lots.
func line_start(k: int) -> float:
	_plan_lines()
	var last := _ls.size() - 1
	if k < 0:
		return _ls[0] + k * (3.0 + SIDE_W)
	if k > last:
		return _ls[last] + _lw[last] + 3.0 + (k - last - 1) * (3.0 + SIDE_W)
	return _ls[k]


func line_width(k: int) -> float:
	_plan_lines()
	return _lw[k] if k >= 0 and k < _lw.size() else SIDE_W


func line_mid(k: int) -> float:
	return line_start(k) + line_width(k) * 0.5


## The near corner of block cell i (u or v), inside the map or out.
func cell_start(i: int) -> float:
	return line_start(i) + line_width(i)


## How far the outskirts reach past the city's last street, in lots.
func out_reach() -> float:
	return OUT_RINGS * (3.0 + SIDE_W)


## Is this stretch of street open, inside the map or out in the outskirts?
## (Streets inside follow street_open; outside, every street is open, as far as
## the last ring, and only on the land: the -v side is the harbour.)
func road_open(axis: int, line: int, seg: int) -> bool:
	var count := maxi(grid.width, grid.height)
	if line >= 0 and line <= count and seg >= 0 and seg < count:
		return street_open(axis, line, seg)
	if axis == 0:
		return line >= 0 and line <= count + OUT_RINGS and seg >= -OUT_RINGS and seg < count + OUT_RINGS
	return line >= -OUT_RINGS and line <= count + OUT_RINGS and seg >= 0 and seg < count + OUT_RINGS


## How much light reaches (u, v): 1 on the map, falling to 0 in the dark a few
## blocks out. Everything out there (ground, buildings, traffic, boats) uses it.
func edge_light(at: Vector2) -> float:
	var n := _span()
	var dx := maxf(0.0, maxf(-at.x, at.x - n) - FADE_FROM)
	var dy := maxf(0.0, maxf(HARBOUR_EDGE - at.y, at.y - n) - FADE_FROM)
	var d := sqrt(dx * dx + dy * dy)
	if d <= 0.0:
		return 1.0
	# steepest just past the edge, so the map's own last street still reads as its edge
	return pow(1.0 - clampf(d / (out_reach() - FADE_FROM), 0.0, 1.0), 1.7)


## A modulate that dims a sprite towards black by edge light l.
static func shade(l: float) -> Color:
	return Color(l, l, l, 1.0)


func _world_layers() -> Array[Node2D]:
	var out: Array[Node2D] = [_ground_layer, _harbour_layer, _shadow_layer, _lamp_layer, _wash_layer, _pools_layer, _marks_layer, _routes_layer,
			_dark_layer, _far_layer]
	out.append_array(_band_layers)
	out.append_array(_gap_layers)
	out.append(_edges_layer)
	out.append(_beams_layer)
	out.append(_routes_over)
	out.append(_shine_layer)
	return out


## Something changed (camera, selection, hover, mood or data): redraw what it
## touched. Each layer remembers what it was drawn from, so a hover only
## re-records the one or two diagonals of buildings whose outlines changed,
## and a mood fade re-records nothing (the light is applied on the GPU).
func redraw_all() -> void:
	var started := Time.get_ticks_usec()
	_redraw_all()
	hover_ms += (Time.get_ticks_usec() - started) / 1000.0


func _redraw_all() -> void:
	queue_redraw()
	if _ground_layer != null:
		if _ground_dirty:
			_ground_dirty = false
			_ground_layer.queue_redraw()
		_drawn_zoom = zoom
		_band_mat.set_shader_parameter("ambient", mood["ambient"])
		_band_mat.set_shader_parameter("lights", mood["lights"])
		for m: ShaderMaterial in [_band_mat, _grade_mat]:
			m.set_shader_parameter("saturation", mood.get("saturation", 1.0))
			var g: Color = mood.get("grade", Color.WHITE)
			m.set_shader_parameter("grade", Vector3(g.r, g.g, g.b))
		_band_mat.set_shader_parameter("contrast", mood.get("contrast", 1.0))
		_marks_layer.queue_redraw()
		redraw_orders()
		_ensure_bands()
		var lights_on: bool = mood["lights"] > 0.01
		_lights_were_on = lights_on
		for block: Block in grid.blocks.values():
			var item: Node2D = _block_items.get(block.block_id)
			if item == null:
				continue
			var sig := _block_signature(block, lights_on)
			if _block_sig.get(block.block_id) != sig:
				_block_sig[block.block_id] = sig
				item.queue_redraw()
		if outskirts.set_lights(lights_on):
			_far_layer.queue_redraw()
		_update_shade()
		for layer in _gap_layers:
			layer.queue_redraw()
		# Painted territory: rebuilt (and eased in) only when control changes;
		# its lines are sized in the shader, so zooming needs no redraw.
		var first := _turf.sig == 0
		var repaint := _turf.update(self, grid, not first)
		_turf.update_plan(self, grid)
		if repaint or first:
			_wash_layer.queue_redraw()
			_edges_layer.queue_redraw()
		_beams.update(grid)
		_redraw_beams()
		_apply_camera()


## Everything a block's buildings are drawn from, hashed.
func _block_signature(block: Block, lights_on: bool) -> int:
	var id := block.block_id
	if block.shape == Block.Shape.ANNEX and grid.blocks.has(block.partner_id):
		var anchor: Block = grid.blocks[block.partner_id]
		return hash([_block_signature(anchor, lights_on), id])
	var hl := [selected_ids.has(id), hot_slot if id == hot_block_id else -9,
			focus_slot if id == focus_block_id else -9, valid_slots.get(id, []),
			inspect_slot if inspect_block == block else -9]
	var data := []
	var trimmed := false
	for k in block.businesses.size():
		data.append(stage.look_of(block.businesses[k]))
		if _trimmed(block, k):
			data.append(block.businesses[k].owner_gang_id)
			trimmed = true
		data.append(_art_at(block, k) if k < RING.size() else "")
	data.append(orders.roof_state(id))
	var d := hash(data)
	_block_data[id] = d
	var parts := [d, hl, lights_on, target_mode, block_aim]
	if trimmed or hl != [false, -9, -9, [], -9]:
		parts.append(snappedf(log(zoom), 0.3))   ## outline thickness is drawn for the zoom
	return hash(parts)


## Shadows and lamp pools fade with the mood through their layers' modulate;
## the shadows are only re-recorded when they lengthen or shorten noticeably.
func _update_shade() -> void:
	var alpha: float = mood["shadow_alpha"]
	var lamps: float = mood["lamps"]
	_shadow_layer.visible = alpha > 0.005
	_shadow_layer.modulate = Color(1, 1, 1, alpha / 0.3)
	_lamp_layer.visible = lamps > 0.005
	_lamp_layer.modulate = Color(1, 1, 1, lamps)
	var sig := [snappedf(mood["shadow_len"], 0.1), grid, _block_data.hash()]
	if sig != _shade_sig:
		_shade_sig = sig
		_shadow_layer.queue_redraw()
		_lamp_layer.queue_redraw()


func _redraw_beams() -> void:
	_pools_layer.queue_redraw()
	_beams_layer.queue_redraw()


## Only the screen-space bits changed (cursor badge, toast).
func redraw_screen() -> void:
	if _screen_layer != null:
		_screen_layer.queue_redraw()


## The dotted lines changed, or their dots need sizing for a new zoom.
func redraw_orders() -> void:
	_routes_layer.queue_redraw()
	_routes_over.queue_redraw()
	redraw_screen()


## Lots the week's plan would win ([[block_id, slot], ...]): hatched on the ground.
func set_provisional(lots: Array) -> void:
	_turf.plan = lots


## Move the world layers to the camera. Cheap: nothing is re-recorded, unless
## the zoom has drifted far from the one line widths were drawn for.
func _apply_camera() -> void:
	if _ground_layer == null:
		return
	for layer: Node2D in _world_layers():
		layer.position = pan + jolt
		layer.scale = Vector2(zoom, zoom)
	_update_weather()
	_ground_layer.modulate = mood["ambient"]
	_screen_layer.queue_redraw()
	gang.queue_redraw()
	if _card != null and _card.visible:
		_place_card()


func _camera_moved() -> void:
	_apply_camera()
	var settled := absf(zoom - _zoom_target) < 0.0005
	if settled and _drawn_zoom > 0.0 and absf(log(zoom / _drawn_zoom)) > log(1.35):
		redraw_all()
	_moved_pending = true              ## view_moved goes out from _process, at most ~8 times a second


## Panning or zooming moves the city under a still mouse, so the hover has to
## be re-checked, but doing that (a pick plus a redraw) every frame of a pan
## made panning stutter. Tell listeners a few times a second instead.
var _moved_pending := false
var _moved_wait := 0.0


func _step_moved(delta: float) -> void:
	_moved_wait -= delta
	if _moved_pending and _moved_wait <= 0.0:
		_moved_pending = false
		_moved_wait = 0.12
		view_moved.emit()


func _build_glow() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.45))
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var d := Vector2(x + 0.5 - 64.0, y + 0.5 - 64.0).length() / 64.0
			img.set_pixel(x, y, g.sample(minf(d, 1.0)))
	_glow = _sprite_from(img)


## Traffic-light sprites, one per state (0 green, 1 amber, 2 red), packed into
## the atlas like everything else. Real art in sprites/signals/ (PLACEHOLDERS.md)
## is used when all three are there; until then they are painted here.
var _signal_tex: Array[Texture2D] = []
## Lit lamp of each state's sprite, as fractions of its size (0 green, 1 amber, 2 red).
var _signal_lamp: Array[Vector2] = [Vector2(0.5, 46.0 / 64.0), Vector2(0.5, 39.0 / 64.0), Vector2(0.5, 4.0 / 64.0)]
const SIGNAL_H := 52.0              ## world px from the kerb to the top of the signal head
const SIGNAL_ART := ["signals/traffic-light-green", "signals/traffic-light-amber", "signals/traffic-light-red"]
## Rubble of a destroyed building: sprites/rubble/rubble-1.png, -2... drawn like a building on its lot.
var _rubble_art: Array[String] = []


func _build_signal_sprites() -> void:
	for n in range(1, 10):
		var path := "%srubble/rubble-%d.png" % [ART, n]
		if ResourceLoader.exists(path):
			_tex["rubble-%d" % n] = _sprite(path)
			_rubble_art.append("rubble-%d" % n)
	var have := true
	for art_name: String in SIGNAL_ART:
		have = have and ResourceLoader.exists(ART + art_name + ".png")
	if have:
		for art_name: String in SIGNAL_ART:
			_signal_tex.append(_sprite(ART + art_name + ".png"))
		## where each sprite's lit lamp is (fractions of the sprite), measured by the cutter
		var f := FileAccess.open(ART + "signals/lamps.json", FileAccess.READ)
		var spots = JSON.parse_string(f.get_as_text()) if f != null else null
		if spots is Dictionary:
			for k in 3:
				var xy: Array = spots.get(["green", "amber", "red"][k], [0.5, 0.2])
				_signal_lamp[k] = Vector2(xy[0], xy[1])
		return
	const R := 3                           ## painted at 3x, so it stays crisp zoomed in
	var lamp_cols := [Color(0.95, 0.18, 0.12), Color(1.0, 0.72, 0.15), Color(0.25, 0.95, 0.45)]   ## top to bottom
	for state in 3:
		var img := Image.create(12 * R, 64 * R, false, Image.FORMAT_RGBA8)
		img.fill_rect(Rect2i(5 * R, 20 * R, 2 * R, 43 * R), Color(0.16, 0.17, 0.16))      ## post
		img.fill_rect(Rect2i(4 * R, 61 * R, 4 * R, 3 * R), Color(0.12, 0.12, 0.12))       ## foot
		img.fill_rect(Rect2i(2 * R, 0, 8 * R, 23 * R), Color(0.08, 0.11, 0.08))            ## head
		img.fill_rect(Rect2i(2 * R, 0, 1 * R, 23 * R), Color(0.16, 0.2, 0.15))            ## its lit edge
		var lit := 2 - state                   ## red is the top lamp (index 0)
		for k in 3:
			var c: Color = lamp_cols[k]
			c = c if k == lit else c.darkened(0.78)
			var centre := Vector2(6.0, 4.0 + k * 7.0) * R
			for y in range(int(centre.y - 3 * R), int(centre.y + 3 * R)):
				for x in range(int(centre.x - 3 * R), int(centre.x + 3 * R)):
					if Vector2(x + 0.5, y + 0.5).distance_to(centre) <= 2.4 * R:
						img.set_pixel(x, y, c)
		_signal_tex.append(_sprite_from(img))


## Wire sprites, painted here (thin anti-aliased lines need no art): a straight
## piece of contact wire WIRE_PIECE lots long running down-right on screen
## (mirrored for the other axis), and a sagging span wire from kerb pole to kerb
## pole with a hanger over each track. Painted at 4x and mipmapped in the atlas.
var _wire_tex := {}
const WIRE_PAD := 2.0             ## world px of margin round a wire sprite
const WIRE_COL := Color(0.09, 0.085, 0.08)


func _build_wire_sprites() -> void:
	const R := 4.0
	var pad := WIRE_PAD * R
	# contact wire piece
	var dx := WIRE_PIECE * UNIT_W * 0.5 * R
	var dy := WIRE_PIECE * UNIT_H * 0.5 * R
	var img := Image.create(int(ceil(dx + pad * 2.0)), int(ceil(dy + pad * 2.0)), false, Image.FORMAT_RGBA8)
	_wire_line(img, PackedVector2Array([Vector2(pad, pad), Vector2(pad + dx, pad + dy)]), 0.55 * R)
	_wire_tex["run"] = _sprite_from(img)
	# span wire across an avenue, pole to pole
	var d := AVENUE_W - POLE_INSET * 2.0
	var sx := d * UNIT_W * 0.5 * R
	var sy := d * UNIT_H * 0.5 * R
	var sag := SPAN_SAG * R
	img = Image.create(int(ceil(sx + pad * 2.0)), int(ceil(sy + sag + (SPAN_H - WIRE_H) * R + pad * 2.0)), false, Image.FORMAT_RGBA8)
	var pts := PackedVector2Array()
	for i in 25:
		var x := i / 24.0
		pts.append(Vector2(pad + x * sx, pad + x * sy + sag * 4.0 * x * (1.0 - x)))
	_wire_line(img, pts, 0.4 * R)
	for side in [-1.0, 1.0]:
		var x: float = 0.5 + side * TRACK_OFFSET / d
		var top := Vector2(pad + x * sx, pad + x * sy + sag * 4.0 * x * (1.0 - x))
		var drop := (SPAN_H - WIRE_H) * R - sag * 4.0 * x * (1.0 - x)
		_wire_line(img, PackedVector2Array([top, top + Vector2(0, drop)]), 0.35 * R)
		_wire_dot(img, top + Vector2(0, drop * 0.35), 0.9 * R)     ## insulator
	_wire_tex["span"] = _sprite_from(img)
	_wire_tex["span_lots"] = d


## Anti-aliased polyline of half-width hw into img (coverage kept per pixel).
func _wire_line(img: Image, pts: PackedVector2Array, hw: float) -> void:
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var ab := b - a
		var len2 := maxf(ab.length_squared(), 0.0001)
		var lo := Vector2i(int(floor(minf(a.x, b.x) - hw - 1.0)), int(floor(minf(a.y, b.y) - hw - 1.0)))
		var hi := Vector2i(int(ceil(maxf(a.x, b.x) + hw + 1.0)), int(ceil(maxf(a.y, b.y) + hw + 1.0)))
		for y in range(maxi(lo.y, 0), mini(hi.y, img.get_height())):
			for x in range(maxi(lo.x, 0), mini(hi.x, img.get_width())):
				var q := Vector2(x + 0.5, y + 0.5)
				var t := clampf((q - a).dot(ab) / len2, 0.0, 1.0)
				var cover := clampf(hw + 0.5 - q.distance_to(a + ab * t), 0.0, 1.0)
				if cover > img.get_pixel(x, y).a:
					img.set_pixel(x, y, Color(WIRE_COL, cover))


func _wire_dot(img: Image, c: Vector2, r: float) -> void:
	for y in range(int(c.y - r - 1.0), int(c.y + r + 2.0)):
		for x in range(int(c.x - r - 1.0), int(c.x + r + 2.0)):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				var cover := clampf(r + 0.5 - Vector2(x + 0.5, y + 0.5).distance_to(c), 0.0, 1.0)
				if cover > img.get_pixel(x, y).a:
					img.set_pixel(x, y, Color(0.2, 0.17, 0.12, cover))


var _overhead_list := []          ## [gap, depth, item, screen rect]: poles (prop dicts) and wire pieces
var _overhead_for: CityGrid = null


## Poles on both kerbs of every avenue that trams run along, a span wire across
## between each pair, and a contact wire over each track from end to end of
## the run (city edge to city edge, or first pole to last on a closed-off run).
func _overhead() -> Array:
	if _overhead_for == grid or _gap_layers.is_empty() or not _wire_tex.has("run"):
		return _overhead_list
	_overhead_for = grid
	_overhead_list.clear()
	_plan_streets()
	var count := maxi(grid.width, grid.height)
	var n := _span()
	var run_tex: Texture2D = _wire_tex["run"]
	var span_tex: Texture2D = _wire_tex["span"]
	var span_d: float = _wire_tex["span_lots"]
	var px := 1.0 / 4.0                          ## sprites were painted at 4x
	for axis in 2:
		for k in range(count + 1):
			if not is_avenue(k):
				continue
			var mid := _street_mid(k)
			var c0 := _ls[k] + POLE_INSET
			var c1 := _ls[k] + _lw[k] - POLE_INSET
			var seg := 0
			while seg < count:
				if not street_open(axis, k, seg):
					seg += 1
					continue
				var first := seg
				while seg < count and street_open(axis, k, seg):
					seg += 1
				if seg - first < 3:
					continue              ## too short for a tram (_spawn_trams), so no wires
				var spots: Array[float] = []
				for b in range(first, seg):
					for f: float in POLE_SPOTS:
						spots.append(_bs(b) + f)
				var whole := first == 0 and seg == count
				var t0: float = 0.0 if whole else spots[0]
				var t1: float = n if whole else spots[-1]
				var gp := func(t: float, c: float) -> Vector2: return Vector2(t, c) if axis == 0 else Vector2(c, t)
				# poles and span wires
				for t in spots:
					for c in [c0, c1]:
						var at: Vector2 = gp.call(t, c)
						var look := "pole"
						if _tex.has(POLE_BARE):
							## far kerb: a bracket arm over the avenue (varied); near kerb: a plain post
							var pick := int(absf(t * 7.0 + k * 13.0 + axis * 5.0)) % POLE_LOOKS.size()
							look = POLE_LOOKS[pick] if c == c0 else POLE_BARE
							if not _tex.has(look):
								look = POLE_LOOKS[0]
						if _tex.has(look):
							var tex: Texture2D = _tex[look]
							var w := UNIT_W * POLE_W
							var foot := POLE_FOOT
							if look != "pole":
								w = tex.get_width() * POLE_H / tex.get_height()
								foot = 0.99
							var h := tex.get_height() * w / tex.get_width()
							var p := world(at.x, at.y)
							var prop := {"art": look, "at": at, "flip": axis == 0, "width": w / UNIT_W, "foot": foot}
							_overhead_list.append([_mover_gap(at), at.x + at.y, prop, Rect2(p.x - w * 0.5, p.y - h, w, h)])
					var a: Vector2 = gp.call(t, c0)
					var b2: Vector2 = gp.call(t, c0 + span_d)
					var pa := world(a.x, a.y) - Vector2(0, SPAN_H)
					var pb := world(b2.x, b2.y) - Vector2(0, SPAN_H)
					var sz := span_tex.get_size() * px
					var left := minf(pa.x, pb.x) - WIRE_PAD
					var centre: Vector2 = gp.call(t, mid)
					_overhead_list.append([_mover_gap(centre), centre.x + centre.y,
							{"tex": span_tex, "rect": Rect2(left, pa.y - WIRE_PAD, sz.x, sz.y), "flip": pb.x < pa.x},
							Rect2(left, pa.y - WIRE_PAD, sz.x, sz.y)])
				# contact wires, in pieces
				var pieces := maxi(1, int(ceil((t1 - t0) / WIRE_PIECE)))
				var l := (t1 - t0) / pieces
				var s := l / WIRE_PIECE
				var sz := run_tex.get_size() * px * s
				for c in [mid - TRACK_OFFSET, mid + TRACK_OFFSET]:
					for i in pieces:
						var a: Vector2 = gp.call(t0 + i * l, c)
						var b2: Vector2 = gp.call(t0 + (i + 1) * l, c)
						var pa := world(a.x, a.y) - Vector2(0, WIRE_H)
						var pb := world(b2.x, b2.y) - Vector2(0, WIRE_H)
						var r := Rect2(minf(pa.x, pb.x) - WIRE_PAD * s, pa.y - WIRE_PAD * s, sz.x, sz.y)
						var centre := (a + b2) * 0.5
						_overhead_list.append([_mover_gap(centre), centre.x + centre.y,
								{"tex": run_tex, "rect": r, "flip": pb.x < pa.x}, r])
	return _overhead_list


func _build_weather() -> void:
	_weather = ColorRect.new()
	_weather.mouse_filter = Control.MOUSE_FILTER_IGNORE   ## sized to the map's free area in _update_weather
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/ui/city_weather.gdshader")
	if ResourceLoader.exists("res://assets/art/fx/cloud-noise.png"):
		m.set_shader_parameter("noise_tex", _mip("res://assets/art/fx/cloud-noise.png"))
	_weather.material = m
	add_child(_weather)


## Switch to a CityMood preset, fading over `ease` seconds (or at once).
func set_mood(new_name: String, instant := false, ease := 1.5) -> void:
	mood_name = new_name
	_mood_from = mood.duplicate()
	_mood_to = CityMood.get_preset(new_name)
	_mood_t = 1.0 if instant else 0.0
	_mood_ease = maxf(ease, 0.01)
	_cycle_hold = 0.0
	if instant:
		mood = _mood_to.duplicate()
	_toast = new_name
	_toast_left = 2.5
	redraw_all()


## Keep the city at this hour (0-24), light and citizens both, until let_time_go().
## flying: it's on its way to another hour, so only the light follows. With the
## day cycle turned off the light stays as it is.
func hold_hour(hour: float, flying := false) -> void:
	var first := held_hour < 0.0
	held_hour = fposmod(hour, 24.0)
	time_flies = flying
	if not cycle_on:
		return
	mood = CityMood.at_hour(held_hour)
	mood["lights"] = maxf(mood["lights"], 0.011)    ## windows stay recorded, so night can come and go without redrawing every building
	_mood_t = 1.0
	if first:
		redraw_all()
	else:
		_apply_mood_light()
		for layer in _gap_layers:
			layer.queue_redraw()


## Back to the cycle, on a new morning.
func let_time_go() -> void:
	if held_hour < 0.0:
		return
	held_hour = -1.0
	time_flies = false
	if cycle_on:
		_cycle_part = 1
		set_mood("Clear day", true)
		_toast_left = 0.0


## The mood's light on the GPU-side bits only: shader uniforms and layer modulates.
func _apply_mood_light() -> void:
	if _ground_layer == null:
		return
	_band_mat.set_shader_parameter("ambient", mood["ambient"])
	_band_mat.set_shader_parameter("lights", mood["lights"])
	for m: ShaderMaterial in [_band_mat, _grade_mat]:
		m.set_shader_parameter("saturation", mood.get("saturation", 1.0))
		var g: Color = mood.get("grade", Color.WHITE)
		m.set_shader_parameter("grade", Vector3(g.r, g.g, g.b))
	_band_mat.set_shader_parameter("contrast", mood.get("contrast", 1.0))
	_ground_layer.modulate = mood["ambient"]
	_update_shade()
	_update_weather()
	queue_redraw()                         ## the sky colour
	if _cycle_button != null:
		_cycle_button.queue_redraw()       ## its sun and moon follow the light


## On to the next part of the day, easing in over a minute.
func _cycle_next() -> void:
	_cycle_part = (_cycle_part + 1) % CYCLE_DAY.size()
	var options: Array = CYCLE_DAY[_cycle_part]
	var pick := _cycle_rng.randf()
	var next: String = options[-1][0]
	for o: Array in options:
		pick -= o[1]
		if pick <= 0.0:
			next = o[0]
			break
	set_mood(next, false, CYCLE_EASE)


## Turn the day and weather cycle on or off. Off settles on a clear day.
func set_cycle(on: bool) -> void:
	cycle_on = on
	if on:
		_cycle_part = 1
		for k in CYCLE_DAY.size():
			for o: Array in CYCLE_DAY[k]:
				if o[0] == mood_name:
					_cycle_part = k
		_cycle_hold = 0.0
		_toast = "Day and weather cycle on"
		_toast_left = 2.5
		redraw_screen()
	else:
		set_mood("Clear day", false, 3.0)
		_toast = "Cycle off: clear day"
	if _cycle_button != null:
		_cycle_button.queue_redraw()
	cycle_changed.emit(on)


## The toggle sits in the top right corner of the map, clear of the HUD.
func _place_cycle_button() -> void:
	if _cycle_button == null:
		_cycle_button = CycleToggle.new()
		_cycle_button.view = self
		add_child(_cycle_button)
	var at := Vector2(size.x - hud_right - _cycle_button.size.x - 14.0, hud_top + 14.0)
	if _cycle_button.position != at:
		_cycle_button.position = at
	if _mute_button == null:
		_mute_button = MuteToggle.new()
		add_child(_mute_button)
	var mute_at := at - Vector2(_mute_button.size.x + 8.0, 0.0)
	if _mute_button.position != mute_at:
		_mute_button.position = mute_at


## Sound on/off for the whole game (the Master bus), beside the cycle switch.
class MuteToggle extends Control:
	var hover := false

	func _init() -> void:
		size = Vector2(34, 34)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "Sound on/off"
		mouse_entered.connect(func(): hover = true; queue_redraw())
		mouse_exited.connect(func(): hover = false; queue_redraw())

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
			queue_redraw()
			accept_event()

	func _draw() -> void:
		var muted := AudioServer.is_bus_mute(0)
		var r := Rect2(Vector2.ZERO, size)
		var brass := Color(0.78, 0.62, 0.32) if not hover else Color(0.92, 0.76, 0.42)
		draw_rect(r, Color(0.07, 0.09, 0.07, 0.88))
		draw_rect(r.grow(-1), brass, false, 2.0)
		var ink := Color(1.0, 0.9, 0.7) if not muted else Color(0.7, 0.66, 0.58)
		var icon := HudBrass.icon_tex("sound-off" if muted else "sound-on")
		if icon != null:
			## the brass speaker horn (Gemini map icons)
			var side := size.y - 4.0
			draw_texture_rect(icon, Rect2(Vector2((size.x - side) * 0.5, 2.0), Vector2(side, side)), false,
					Color.WHITE if not muted else Color(0.85, 0.82, 0.78))
			return
		# a speaker: box and cone
		draw_colored_polygon(PackedVector2Array([Vector2(7, 13), Vector2(12, 13), Vector2(18, 8),
				Vector2(18, 26), Vector2(12, 21), Vector2(7, 21)]), ink)
		if muted:
			draw_line(Vector2(21, 13), Vector2(28, 21), Color(0.9, 0.35, 0.3), 2.0)
			draw_line(Vector2(28, 13), Vector2(21, 21), Color(0.9, 0.35, 0.3), 2.0)
		else:
			draw_arc(Vector2(18, 17), 5.0, -0.9, 0.9, 8, ink, 1.5)
			draw_arc(Vector2(18, 17), 9.0, -0.9, 0.9, 10, ink, 1.5)


## A small brass-rimmed switch: sun and moon, lit when the cycle runs.
class CycleToggle extends Control:
	var view: Control
	var hover := false

	func _init() -> void:
		size = Vector2(132, 34)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "Day, night and weather cycle (on/off)"
		mouse_entered.connect(func(): hover = true; queue_redraw())
		mouse_exited.connect(func(): hover = false; queue_redraw())

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			view.set_cycle(not view.cycle_on)
			accept_event()

	func _draw() -> void:
		var on: bool = view.cycle_on
		var r := Rect2(Vector2.ZERO, size)
		var brass := Color(0.78, 0.62, 0.32) if not hover else Color(0.92, 0.76, 0.42)
		draw_rect(r, Color(0.07, 0.09, 0.07, 0.88))
		draw_rect(r.grow(-1), brass, false, 2.0)
		# sun and moon: the sun lit by day, the moon by night, both dim when off
		var night: float = clampf(float(view.mood.get("lights", 0.0)), 0.0, 1.0)
		var sun_tex := HudBrass.icon_tex("day")
		var moon_tex := HudBrass.icon_tex("night")
		if sun_tex != null and moon_tex != null:
			## brass sun and moon (Gemini map icons), each lit in its own time
			draw_texture_rect(sun_tex, Rect2(Vector2(4, 3), Vector2(28, 28)), false, Color(1, 1, 1, (1.0 - night * 0.7) if on else 0.35))
			draw_texture_rect(moon_tex, Rect2(Vector2(30, 3), Vector2(28, 28)), false, Color(1, 1, 1, (0.3 + night * 0.7) if on else 0.35))
			draw_string(ThemeDB.fallback_font, Vector2(62, 22), "Cycle on" if on else "Cycle off", HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
					Color(1.0, 0.9, 0.7) if on else Color(0.7, 0.66, 0.58))
			return
		var sun := Vector2(18, 17)
		var lit_sun := Color(1.0, 0.82, 0.35, (1.0 - night * 0.7) if on else 0.3)
		draw_circle(sun, 6.0, lit_sun)
		for k in 8:
			var d := Vector2.from_angle(k * TAU / 8.0)
			draw_line(sun + d * 8.0, sun + d * 11.0, lit_sun, 1.5)
		var moon := Vector2(42, 17)
		var lit_moon := Color(0.85, 0.88, 1.0, (0.3 + night * 0.7) if on else 0.3)
		draw_circle(moon, 7.0, lit_moon)
		draw_circle(moon + Vector2(3.5, -2.5), 6.0, Color(0.07, 0.09, 0.07))
		var font := ThemeDB.fallback_font
		var text := "Cycle on" if on else "Cycle off"
		draw_string(font, Vector2(58, 22), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
				Color(1.0, 0.9, 0.7) if on else Color(0.7, 0.66, 0.58))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		set_mood(CityMood.next_name(mood_name))
		var part := -1
		for k in CYCLE_DAY.size():
			for o: Array in CYCLE_DAY[k]:
				if o[0] == mood_name:
					part = k
		if part >= 0:
			_cycle_part = part              ## the cycle carries on from the mood picked by hand
		get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_perf.visible = not _perf.visible
		get_viewport().set_input_as_handled()


## F3: frame rate, average and worst frame time over the last second, and the graphics card.
func _build_perf() -> void:
	_perf = Label.new()
	_perf.visible = false
	_perf.position = Vector2(12, 12)
	_perf.add_theme_color_override("font_color", Color(1, 1, 0.75))
	_perf.add_theme_color_override("font_shadow_color", Color.BLACK)
	_perf.add_theme_constant_override("shadow_offset_x", 1)
	_perf.add_theme_constant_override("shadow_offset_y", 1)
	_perf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_perf)


func _step_perf(delta: float) -> void:
	_perf_frames += 1
	_perf_time += delta
	_perf_worst = maxf(_perf_worst, delta)
	if _perf_time < 1.0:
		return
	_perf.position = Vector2(12, hud_top + 12)
	if _perf.visible:
		_perf.text = "%d fps   avg %.1f ms   worst %.1f ms   cars %d\n%s" % [
				Engine.get_frames_per_second(), _perf_time * 1000.0 / _perf_frames, _perf_worst * 1000.0,
				_cars.size(), RenderingServer.get_video_adapter_name()]
		if citizens != null and citizens.grid != null:
			var cs := citizens.stats()
			_perf.text += "\n%s   citizens %d   on the streets %d" % [cs["hour"], cs["citizens"], cs["on_streets"]]
	_perf_frames = 0
	_perf_time = 0.0
	_perf_worst = 0.0


func _build_card() -> void:
	_card = PanelContainer.new()
	## An index card from the file on this business.
	var style := HudStyle.card_box(HudStyle.PAPER_LIGHT, HudStyle.MUTED, 1, 6)
	style.border_width_top = 4
	style.border_color = HudStyle.INK_RED
	style.set_content_margin_all(12)
	_card.add_theme_stylebox_override("panel", style)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_text = RichTextLabel.new()
	_card_text.bbcode_enabled = true
	_card_text.fit_content = true
	_card_text.scroll_active = false
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.custom_minimum_size = Vector2(300, 0)
	_card_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_card_text)
	_card.visible = false
	add_child(_card)


## Show the card above a building. `bbcode` comes from main.gd, which knows the game state.
func inspect(block: Block, slot: int, bbcode: String) -> void:
	inspect_block = block
	inspect_slot = slot
	_card_text.text = bbcode
	_card.visible = true
	_card.reset_size()
	_card_size = _card.get_combined_minimum_size()
	_card.size = _card_size
	_place_card()
	redraw_all()


func close_card() -> void:
	inspect_block = null
	inspect_slot = -1
	_card.visible = false
	redraw_all()


func _place_card() -> void:
	if inspect_block == null:
		return
	var lot := lot_centre_units(inspect_block, inspect_slot)
	var b: Business = inspect_block.businesses[inspect_slot]
	var art := _art_at(inspect_block, inspect_slot)
	var top := world(lot.x, lot.y)
	if not is_down(inspect_block, inspect_slot) and _tex.has(art):
		var sr := _lot_rect(inspect_block, inspect_slot, art)
		top = sr.position + Vector2(sr.size.x * 0.5, 0)
	var anchor := to_screen(top)
	var cs := _card_size                ## measured once in inspect(): re-laying out the text every frame of a pan was slow
	var pos := anchor + Vector2(-cs.x * 0.5, -cs.y - 22)
	if pos.y < hud_top + 6:
		pos.y = anchor.y + 40 + (_lot_rect(inspect_block, inspect_slot, art).size.y * zoom if _tex.has(art) else 0.0)
	pos.x = clampf(pos.x, 6, maxf(6, size.x - hud_right - cs.x - 6))
	pos.y = clampf(pos.y, hud_top + 6, maxf(hud_top + 6, size.y - hud_bottom - cs.y - 6))
	_card.position = pos

# ---------------------------------------------------------------- geometry

static func world(u: float, v: float) -> Vector2:
	return Vector2((u - v) * UNIT_W * 0.5, (u + v) * UNIT_H * 0.5)


func to_screen(p: Vector2) -> Vector2:
	return p * zoom + pan


func to_world(s: Vector2) -> Vector2:
	return (s - pan) / zoom


## Unit coordinates (u, v) under a screen position.
func units_at(s: Vector2) -> Vector2:
	var p := to_world(s)
	var a := p.x / (UNIT_W * 0.5)
	var b := p.y / (UNIT_H * 0.5)
	return Vector2((a + b) * 0.5, (b - a) * 0.5)


## Lay out the street lines: a few avenues (the outer ring and two cross-town
## avenues each way), side streets everywhere else.
func _plan_lines() -> void:
	if _lines_for == grid:
		return
	_lines_for = grid
	var count := maxi(grid.width, grid.height)
	var avenues := grid.avenue_lines()
	_ls.clear()
	_lw.clear()
	var pos := 0.0
	for k in range(count + 1):
		var w := AVENUE_W if avenues.has(k) else (MOTOR_W if k == grid.motorway_line else SIDE_W)
		_ls.append(pos)
		_lw.append(w)
		pos += w + 3.0
	_band_centre.clear()
	for d in range(grid.width + grid.height - 1):
		var total := 0.0
		var n := 0
		for x in range(grid.width):
			var y := d - x
			if y >= 0 and y < grid.height:
				total += _bs(x) + _bs(y) + 3.0
				n += 1
		_band_centre.append(total / maxi(n, 1))


func is_avenue(k: int) -> bool:
	_plan_lines()
	if k < 0 or k >= _lw.size():
		return false                  ## the outskirts' own streets are side streets
	return _lw[k] > SIDE_W + 0.01 and k != grid.motorway_line


func _bs(i: int) -> float:
	return _ls[i] + _lw[i]


func _street_mid(k: int) -> float:
	return _ls[k] + _lw[k] * 0.5


func _span() -> float:
	_plan_lines()
	var count := maxi(grid.width, grid.height)
	return _ls[count] + _lw[count]


func _origin(block: Block) -> Vector2:
	_plan_lines()
	return Vector2(_bs(block.grid_x), _bs(block.grid_y))


## Middle of a block, in lots (for pointing the camera at it).
func block_centre_units(block: Block) -> Vector2:
	return _origin(block) + Vector2(1.5, 1.5)


## The cell (block index) a u or v position belongs to; each street splits down its middle.
func _cell_of(t: float, n: int) -> int:
	var i := 0
	while i + 1 < n and _street_mid(i + 1) <= t:
		i += 1
	return i


## The whole city's side, in lots (outer street included).
func city_span() -> float:
	return _span()


## Middle of a lot, in lots.
func lot_centre_units(block: Block, slot: int) -> Vector2:
	return _lot_units(block, slot) + _lot_size(block, slot) * 0.5


## The top corner of a lot's footprint, in lots. A landmark's one building
## fills its block; the double block's spans it, the built-over street and its
## annex (so its footprint starts at the annex).
func _lot_units(block: Block, slot: int) -> Vector2:
	if block.shape == Block.Shape.LANDMARK:
		return _origin(block)
	if block.shape == Block.Shape.DOUBLE:
		var annex: Block = grid.blocks.get(block.partner_id)
		return _origin(annex) if annex != null else _origin(block)
	var c: Vector2i = RING[slot]
	return _origin(block) + Vector2(c.x, c.y)


## A lot's footprint size, in lots (1 x 1 for a street block's lots).
func _lot_size(block: Block, slot: int) -> Vector2:
	if block.shape == Block.Shape.LANDMARK:
		return Vector2(3, 3)
	if block.shape == Block.Shape.DOUBLE:
		return _origin(block) + Vector2(3, 3) - _lot_units(block, slot)
	return Vector2.ONE


## Which ring cell a lot counts as for facing the street (doors, alley shade):
## a big building's door is in the middle of its near (+v) side.
func lot_cell(block: Block, slot: int) -> Vector2i:
	if block.is_big():
		return Vector2i(1, 2)
	return RING[slot]


## Screen position (this view's coordinates) of the middle of a lot's ground,
## for overlays the HUD draws (extort picks).
func lot_screen(block: Block, slot: int) -> Vector2:
	var c := lot_centre_units(block, slot)
	return to_screen(world(c.x, c.y))


## Top middle of a lot's building in world px, where its pin stands.
func lot_top(block: Block, slot: int) -> Vector2:
	var art := _art_at(block, slot)
	if not is_down(block, slot) and _tex.has(art):
		var r := _lot_rect(block, slot, art)
		return r.position + Vector2(r.size.x * 0.5, 0)
	var c := lot_centre_units(block, slot)
	return world(c.x, c.y)


func _diamond(u: float, v: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([world(u, v), world(u + w, v), world(u + w, v + h), world(u, v + h)])


## The sprite drawn for a business (the HUD pins it to the ledger as a photo).
func building_texture(b: Business) -> Texture2D:
	if grid != null:
		for block: Block in grid.blocks.values():
			var i := block.businesses.find(b)
			if i >= 0 and i < RING.size():
				var art := _art_at(block, i)
				return _tex.get(BACK_FRONT.get(art, art.trim_suffix("_back")))   ## the photo is of its front
	return _tex.get(_art_for(b))


func _art_for(b: Business) -> String:
	var key: String = Business.EconType.keys()[b.econ_type]
	if key == "RESIDENCE":
		var h := absi(hash(b.business_id))
		return RESIDENCE_ART[h % RESIDENCE_ART.size()]
	var art: String = ECON_ART.get(key, FALLBACK_ART)
	if ECON_VARIANTS.has(key):
		var looks: Array = ECON_VARIANTS[key].filter(func(a): return _tex.has(a))
		if not looks.is_empty():
			art = looks[absi(hash(b.business_id)) % looks.size()]
	return art if _tex.has(art) else FALLBACK_ART


## The street a lot fronts: "pv" / "pu" (the near sides, +v and +u, facing the
## camera), "mv" / "mu" (the far sides). A lot on two sides takes the near one
## first, then whichever street is open. Doors and buildings agree on this.
func lot_side(block: Block, slot: int) -> String:
	var c := lot_cell(block, slot)
	var gx := block.grid_x
	var gy := block.grid_y
	var sides := []
	if c.y == 2:
		sides.append(["pv", street_open(0, gy + 1, gx)])
	if c.x == 2:
		sides.append(["pu", street_open(1, gx + 1, gy)])
	if c.y == 0:
		sides.append(["mv", street_open(0, gy, gx)])
	if c.x == 0:
		sides.append(["mu", street_open(1, gx, gy)])
	if sides.is_empty():
		return "pv"
	for s in sides:
		if s[1]:
			return s[0]
	return sides[0][0]


## Every sprite has its front on its down-left face (looking along +v).
## Mirrored, the front looks along +u. A lot on a far street shows its back
## (a _back sprite where there is one), mirrored the same way.
func _flipped(block: Block, slot: int) -> bool:
	if block.is_big():
		return false
	var side := lot_side(block, slot)
	if block.businesses[slot].is_police():
		return false                     ## its sign has to read
	if slot == 4 and block.shape == Block.Shape.STREET:
		## the near corner fronts two streets: either way round is right
		return absi(hash([block.block_id, "corner"])) % 2 == 1
	return side == "pu" or side == "mu"


## The art drawn on a lot: the business's own look, or for homes on a terraced
## side of a block, that side's house family (front or back as the lot faces).
func _art_at(block: Block, slot: int) -> String:
	var b: Business = block.businesses[slot]
	var art := _art_for(b)
	if b.econ_type != Business.EconType.RESIDENCE or block.shape != Block.Shape.STREET:
		return art
	var side := lot_side(block, slot)
	var house := ""
	if slot == 4 or slot == 0:
		if float(absi(hash([block.block_id, "corner", slot])) % 1000) / 1000.0 < TERRACE_SHARE + 0.15:
			house = CORNER_HOUSES[absi(hash([block.block_id, slot])) % CORNER_HOUSES.size()]
	else:
		var row := absi(hash([block.block_id, side]))
		if float(row % 1000) / 1000.0 < TERRACE_SHARE:
			house = ROW_HOUSES[(row / 1000) % ROW_HOUSES.size()]
	if house == "" or not _tex.has(house):
		return art
	if side == "mv" or side == "mu":
		var back: String = BACK_OF.get(house, house + "_back")
		return back if _tex.has(back) else house
	return house


func _sprite_rect(art_name: String, lot: Vector2, fp := Vector2.ONE, flip := false, side := "pv") -> Rect2:
	var tex: Texture2D = _tex[art_name]
	if _plot.has(art_name) and fp == Vector2.ONE:
		return _plot_rect(art_name, tex, lot, flip, side)
	if fp != Vector2.ONE:
		## big buildings: framed on their whole footprint, no inset (they fill it)
		var fw := (fp.x + fp.y) * UNIT_W * 0.5
		var fh := tex.get_height() * fw / tex.get_width()
		var bottom := world(lot.x + fp.x, lot.y + fp.y)
		return Rect2(Vector2(world(lot.x, lot.y + fp.y).x, bottom.y - fh), Vector2(fw, fh))
	var w := UNIT_W * BUILDING_SCALE
	var h := tex.get_height() * w / tex.get_width()
	var centre := world(lot.x + 0.5, lot.y + 0.5)
	var base := centre.y + UNIT_H * (0.5 + BASE_DROP) * BUILDING_SCALE
	return Rect2(Vector2(centre.x - w * 0.5, base - h), Vector2(w, h))


## Where a business's sprite is drawn (world px), whatever its footprint.
func _lot_rect(block: Block, slot: int, art: String) -> Rect2:
	var side := "pv"
	if not block.is_big():
		side = lot_side(block, slot)
		if block.shape == Block.Shape.STREET and (slot == 4 or slot == 0):
			side = "near" if slot == 4 else "far"     ## corner buildings sit in their corner
	return _sprite_rect(art, _lot_units(block, slot), _lot_size(block, slot), _flipped(block, slot), side)


## A house whose painted plot is a rectangle (a terrace is long and shallow):
## not stretched to the square lot, but scaled so its longer side spans the
## lot and set against the lot's street side (side), centred along it.
func _plot_rect(art_name: String, tex: Texture2D, lot: Vector2, flip: bool, side: String) -> Rect2:
	var p: Dictionary = _plot[art_name]
	var left: float = p["left"]           ## sprite px along the down-left face
	var right: float = p["right"]
	var bx: float = p["bottom"][0]
	var by: float = p["bottom"][1]
	var k: float = maxf(left, right) / TERRACE_FILL   ## sprite px per lot
	# the plot in lots: mirrored, the down-left face runs along v instead of u
	var du := (right if flip else left) / k
	var dv := (left if flip else right) / k
	var u0 := lot.x + (1.0 - du) * 0.5
	var v0 := lot.y + (1.0 - dv) * 0.5
	match side:
		"pv": v0 = lot.y + 1.0 - dv
		"pu": u0 = lot.x + 1.0 - du
		"mv": v0 = lot.y
		"mu": u0 = lot.x
		"near":
			u0 = lot.x + 1.0 - du
			v0 = lot.y + 1.0 - dv
		"far":
			u0 = lot.x
			v0 = lot.y
	var s := UNIT_W * 0.5 / k              ## world px per sprite px
	var bottom := world(u0 + du, v0 + dv)
	var sx := (tex.get_width() - bx) if flip else bx
	return Rect2(bottom - Vector2(sx, by) * s, Vector2(tex.get_width(), tex.get_height()) * s)


# ---------------------------------------------------------------- picking

## What is under a screen position: {"block": Block or null, "slot": int}.
## Buildings are hit by their painted pixels, front-most first, so clicking a
## tall building's roof picks that building and not the lot behind it.
const PICK_RISE := 420.0            ## world px a building sprite can stand above its block's top corner


func pick(s: Vector2) -> Dictionary:
	var started := Time.get_ticks_usec()
	var hit := _pick(s)
	hover_ms += (Time.get_ticks_usec() - started) / 1000.0
	return hit


func _pick(s: Vector2) -> Dictionary:
	if grid == null:
		return {"block": null, "slot": -1}
	var p := to_world(s)
	var best_depth := -1.0
	var hit := {"block": null, "slot": -1}
	for block: Block in grid.blocks.values():
		# Skip blocks whose buildings can't reach the point: a block's sprites
		# stay within its diamond's width and rise at most PICK_RISE above it.
		var o := _origin(block)
		var left := world(o.x, o.y + 3.0).x
		var right := world(o.x + 3.0, o.y).x
		if block.shape == Block.Shape.DOUBLE and not block.businesses.is_empty():
			var fo := _lot_units(block, 0)
			left = minf(left, world(fo.x, fo.y + 3.0).x)
			right = maxf(right, world(fo.x + 3.0, fo.y).x)
		if p.x < left - 8.0 or p.x > right + 8.0:
			continue
		if p.y > world(o.x + 3.0, o.y + 3.0).y + UNIT_H or p.y < world(o.x, o.y).y - PICK_RISE:
			continue
		for i in range(mini(RING.size(), block.businesses.size())):
			if is_down(block, i):
				continue
			var art := _art_at(block, i)
			if not _tex.has(art):
				continue
			var lot := _lot_units(block, i)
			var r := _lot_rect(block, i, art)
			if not r.has_point(p) or lot.x + lot.y <= best_depth:
				continue
			var img: Image = _img[art]
			var fx := (p.x - r.position.x) / r.size.x
			if _flipped(block, i) and not block.is_big():
				fx = 1.0 - fx
			var px := clampi(int(fx * img.get_width()), 0, img.get_width() - 1)
			var py := clampi(int((p.y - r.position.y) / r.size.y * img.get_height()), 0, img.get_height() - 1)
			if img.get_pixel(px, py).a > 0.5:
				best_depth = lot.x + lot.y
				hit = {"block": block, "slot": i}
	if hit["block"] != null:
		return hit
	# Ground: which lot or street is under the mouse.
	var uv := units_at(s)
	if uv.x < 0.0 or uv.y < 0.0 or uv.x > _span() or uv.y > _span():
		return hit
	# Each half of a street belongs to the block beside it.
	var bx := _cell_of(uv.x, grid.width)
	var by := _cell_of(uv.y, grid.height)
	var block := grid.get_block(bx, by)
	if block == null:
		return hit
	var local := uv - _origin(block)
	if local.x < 0.0 or local.y < 0.0 or local.x >= 3.0 or local.y >= 3.0:
		return {"block": block, "slot": -1}   ## street or pavement
	if block.shape == Block.Shape.ANNEX:
		var anchor: Block = grid.blocks.get(block.partner_id)
		if anchor != null and not anchor.businesses.is_empty():
			return {"block": anchor, "slot": 0}
	if block.shape != Block.Shape.STREET:
		return {"block": block, "slot": 0 if block.is_big() else -1}
	var slot := RING.find(Vector2i(int(local.x), int(local.y)))
	return {"block": block, "slot": slot}


## Blocks in the grid rectangle between two screen points (for drag-select).
func blocks_between(a: Vector2, b: Vector2) -> Array[Block]:
	var out: Array[Block] = []
	var pa := pick(a)
	var pb := pick(b)
	var ba: Block = pa["block"]
	var bb: Block = pb["block"]
	if ba == null and bb == null:
		return out
	if ba == null:
		ba = bb
	if bb == null:
		bb = ba
	for y in range(mini(ba.grid_y, bb.grid_y), maxi(ba.grid_y, bb.grid_y) + 1):
		for x in range(mini(ba.grid_x, bb.grid_x), maxi(ba.grid_x, bb.grid_x) + 1):
			var blk := grid.get_block(x, y)
			if blk != null:
				out.append(blk)
	return out


# ---------------------------------------------------------------- camera

func fit_city() -> void:
	if grid == null or size.x < 10.0:
		return
	if _glide != null:
		_glide.kill()
	var n := _span()
	var map_w := n * UNIT_W
	var map_h := n * UNIT_H
	var free := Vector2(size.x - hud_right, size.y - hud_top - hud_bottom)
	zoom = clampf(minf((free.x - 20.0) / map_w, (free.y - 20.0) / map_h), 0.15, 2.0)
	pan = Vector2(free.x * 0.5, hud_top + (free.y - map_h * zoom) * 0.5)
	_zoom_target = zoom
	_fitted = true
	redraw_all()
	view_moved.emit()


func _on_resized() -> void:
	if not _fitted:
		fit_city()
	redraw_all()


## Put the camera on a point of the map (in units) at a zoom, at once.
func look_at_units(at: Vector2, z: float) -> void:
	if _glide != null:
		_glide.kill()
	zoom = clampf(z, 0.15, 2.0)
	_zoom_target = zoom
	pan = size * 0.5 - world(at.x, at.y) * zoom
	redraw_all()
	view_moved.emit()


## A picture of the city as it stands, with no territory paint, pins or order
## lines: `px` canvas pixels round the point `at` (in units). The camera goes
## there and back, so hide what lies over the map first. Null without a display.
func photograph(at: Vector2, z: float, px: Vector2) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	if _glide != null:
		_glide.kill()
	var was_zoom := zoom
	var was_pan := pan
	var extras: Array = [_wash_layer, _pools_layer, _marks_layer, _routes_layer, _routes_over, _shine_layer, _edges_layer, _beams_layer, _screen_layer, gang]
	extras = extras.filter(func(layer): return layer.visible)
	for layer in extras:
		layer.visible = false
	close_card()
	## No view_moved and no mouse while it's away: a hover would light the map up again.
	var was_filter := mouse_filter
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	zoom = clampf(z, 0.15, 2.0)
	_zoom_target = zoom
	pan = size * 0.5 - world(at.x, at.y) * zoom
	redraw_all()
	for k in 3:                ## the layers redraw over the next frames
		await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	var to_px := get_viewport().get_final_transform() * get_global_transform_with_canvas()
	var frame: Rect2 = to_px * Rect2((size - px) * 0.5, px)
	shot = shot.get_region(Rect2i(frame).intersection(Rect2i(Vector2i.ZERO, shot.get_size())))
	for layer in extras:
		layer.visible = true
	zoom = was_zoom
	_zoom_target = was_zoom
	pan = was_pan
	mouse_filter = was_filter
	redraw_all()
	return shot


## Move the camera to a point of the map (in units) over a moment.
func glide_to(at: Vector2, z: float) -> void:
	if _glide != null:
		_glide.kill()
	var z0 := zoom
	var z1 := clampf(z, 0.15, 2.0)
	var from := to_world(size * 0.5)
	var to := world(at.x, at.y)
	_glide = create_tween()
	_glide.tween_method(func(t: float):
		zoom = lerpf(z0, z1, t)
		_zoom_target = zoom
		pan = size * 0.5 - from.lerp(to, t) * zoom
		_camera_moved(), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## Pan to a point of the map (in units), then close in on it slowly for `secs`
## seconds. travel_secs() is how long the pan takes: longer from across the city.
func travel_secs(at: Vector2) -> float:
	return clampf(0.55 + units_at(size * 0.5).distance_to(at) * 0.045, 0.6, 1.5)


func visit(at: Vector2, secs: float, air := -1.0, rise := 0.0, near := VISIT_ZOOM) -> void:
	var to := world(at.x, at.y)
	_fly(to, near.x, air if air > 0.0 else travel_secs(at), rise)
	_glide.tween_method(func(z: float): _look(to, z), near.x, near.y, maxf(1.0, secs)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Go up to where most of the city shows. Returns how long that takes.
func overlook(secs: float) -> float:
	secs = maxf(secs, 1.6)
	_fly(_city_middle(), _wide_zoom() * 1.25, secs, 0.0)
	return secs


## One smooth move to a point (world px) and a zoom, rising on the way: a
## little for a long hop, and with rise 1 until most of the city shows.
func _fly(to: Vector2, z1: float, secs: float, rise: float) -> void:
	if _glide != null:
		_glide.kill()
	var from := to_world(size * 0.5)
	var z0 := zoom
	var top := lerpf(0.0, maxf(0.0, (log(z0) + log(z1)) * 0.5 - log(_wide_zoom() * 1.25)), rise)
	top = maxf(top, minf(from.distance_to(to) / 9000.0, 0.35))
	var middle := _city_middle()
	_glide = create_tween()
	_glide.tween_method(func(t: float):
		var e := smoothstep(0.0, 1.0, t)
		var up := pow(sin(PI * t), 2.0)
		_look(from.lerp(to, e).lerp(middle, up * rise * 0.6), exp(lerpf(log(z0), log(z1), e) - top * up)), 0.0, 1.0, secs)
	_glide.tween_callback(redraw_all)           ## lines sized for here, so nothing has to redraw during the slow part


func _look(centre: Vector2, z: float) -> void:
	zoom = z
	_zoom_target = z
	pan = size * 0.5 - centre * z
	_camera_moved()


func _city_middle() -> Vector2:
	return world(_span() * 0.5, _span() * 0.5)


## The zoom at which the whole city fits (as in fit_city).
func _wide_zoom() -> float:
	return clampf(minf((size.x - hud_right - 20.0) / (_span() * UNIT_W), (size.y - hud_top - hud_bottom - 20.0) / (_span() * UNIT_H)), 0.15, 2.0)


## Drag the map by this many pixels.
func pan_by(delta: Vector2) -> void:
	if _glide != null:
		_glide.kill()
	pan += delta
	_camera_moved()


## Person id of whoever is under the mouse on the street, or -1.
func person_under_mouse() -> int:
	return -1 if _hover_citizen.is_empty() or _hover_citizen.get("gone", true) else int(_hover_citizen["pid"])


## Wheel zoom eases towards its target over a few frames, keeping the point
## under the cursor still.
func _zoom_at(s: Vector2, factor: float) -> void:
	if _glide != null:
		_glide.kill()
	_zoom_target = clampf(_zoom_target * factor, 0.15, 2.0)
	_zoom_anchor = s


func _step_zoom(delta: float) -> void:
	if absf(zoom - _zoom_target) < 0.0005:
		return
	var before := to_world(_zoom_anchor)
	zoom = lerpf(zoom, _zoom_target, 1.0 - exp(-16.0 * delta))
	if absf(zoom - _zoom_target) < 0.0005:
		zoom = _zoom_target
	pan = _zoom_anchor - before * zoom
	_camera_moved()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_at(event.position, 1.12)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_at(event.position, 1.0 / 1.12)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = event.pressed
			accept_event()
	elif event is InputEventMouseMotion and _panning:
		pan += event.relative
		_camera_moved()
		accept_event()


var last_process_ms := 0.0          ## how long the last _process took (frame reports)
var hover_ms := 0.0                 ## time in pick() and redraw_all() since the frame report last looked
var bands_drawn := 0                ## building rows re-recorded since the frame report last looked


func _process(delta: float) -> void:
	var started := Time.get_ticks_usec()
	_step_perf(delta)
	_step_zoom(delta)
	_step_moved(delta)
	_turf.step(delta)                 ## a change of territory spreading (shader parameters only)
	if _beams.step(delta):
		_redraw_beams()
	if traffic and grid != null:
		_ensure_bands()
		if _cars.is_empty():
			_spawn_cars()
			_spawn_trams()
			_spawn_walkers()
			motorway.spawn()
		if citizens.grid != grid:
			var game := get_node_or_null("/root/GameState")
			if game != null and game.population != null:
				citizens.setup(self, game.population)
		_walk_clock += delta
		for w in _walkers:
			w["p"] = fposmod(w["p"] + w["dir"] * WALK_SPEED * delta, 4.0 * _ring_side())
		_drive(delta)
		motorway.step(delta)
		harbour.step(delta)
		if harbour.any_visible(Rect2(to_world(Vector2.ZERO), size / zoom)):
			_harbour_layer.queue_redraw()
			_harbour_shown = true
		elif _harbour_shown:
			_harbour_shown = false
			_harbour_layer.queue_redraw()
		citizens.step(delta)
		orders.step(delta)
		gang.step(delta)
		stage.step(delta)
		_step_hover(delta)
		_sort_movers()
	if _mood_t < 1.0:
		_mood_t = minf(1.0, _mood_t + delta / _mood_ease)
		mood = CityMood.blend(_mood_from, _mood_to, smoothstep(0.0, 1.0, _mood_t))
		# A quick fade redraws everything each frame. A minute-long one only moves
		# the GPU-side light every frame, and re-records the layers that bake the
		# light in (trees, markers) twice a second, so the cycle costs next to nothing.
		_mood_redraw += delta
		var lights_on: bool = mood["lights"] > 0.01
		if _mood_ease < 5.0 or _mood_t >= 1.0 or lights_on != _lights_were_on:
			redraw_all()                       ## (windows lighting up or going out re-record the buildings)
		else:
			_apply_mood_light()
			if _mood_redraw > 0.5:
				_mood_redraw = 0.0
				for layer in _gap_layers:
					layer.queue_redraw()
	elif cycle_on and grid != null and held_hour < 0.0:
		_cycle_hold += delta
		if _cycle_hold >= CYCLE_HOLD:
			_cycle_next()
	if map_buttons:
		_place_cycle_button()
	if _toast_left > 0.0:
		_toast_left -= delta
		redraw_screen()
	var d := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		d.x += 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		d.x -= 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		d.y += 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		d.y -= 1
	if Input.is_key_pressed(KEY_HOME):
		fit_city()
	if d != Vector2.ZERO:
		pan += d * 900.0 * delta
		_camera_moved()
	last_process_ms = (Time.get_ticks_usec() - started) / 1000.0


# ---------------------------------------------------------------- drawing

## The city is drawn in three layers so moving cars can be redrawn on their own
## every frame without redrawing thousands of static street markings and
## buildings: this node draws the ground, _traffic_layer the cars, and
## _upper_layer the buildings and everything over them. Cars only ever sit on
## streets, so the buildings that overlap them are always the ones in front.
func _draw() -> void:
	if planner_page:
		HudStyle.draw_planner_page(self, Rect2(Vector2.ZERO, size))
	else:
		# The sky is the window's clear colour: free, where a full-screen
		# rectangle under the city cost a screen's worth of fill every frame.
		RenderingServer.set_default_clear_color(mood["sky"])


func _draw_ground_layer() -> void:
	_c = _ground_layer
	if grid == null:
		_ground_dirty = true
		return
	_draw_ground()


## Territory wash and block highlights: change with play, so kept off the streets layer.
func _draw_harbour_layer() -> void:
	_c = _harbour_layer
	if grid != null and traffic and harbour != null and _harbour_shown:
		harbour.draw(_harbour_layer)


func _draw_dark_layer() -> void:
	if grid != null:
		outskirts.draw_dark(_dark_layer)


func _draw_far_layer() -> void:
	_c = _far_layer
	if grid != null:
		outskirts.draw_far()


func _draw_marks_layer() -> void:
	_c = _marks_layer
	if grid == null:
		return
	_draw_block_highlights()


func _draw_wash_layer() -> void:
	_c = _wash_layer
	if grid != null:
		_draw_territory_wash()


func _draw_pools_layer() -> void:
	if grid != null:
		_beams.draw_pools(_pools_layer, self, _glow)


func _draw_beams_layer() -> void:
	if grid != null:
		_beams.draw(_beams_layer, self)


func _draw_shadow_layer() -> void:
	_c = _shadow_layer
	if grid != null:
		_draw_shadows()


func _draw_lamp_layer() -> void:
	_c = _lamp_layer
	if grid != null:
		_draw_lamps()


## Put every car and walker in its gap and redraw the gaps that changed. Each
## gap keeps its own list, so drawing a gap doesn't walk every mover.
func _sort_movers() -> void:
	var gaps := _gap_layers.size()
	if _gap_movers.size() != gaps:
		_gap_movers.resize(gaps)
	for k in gaps:
		_gap_movers[k] = []
	# Only what's on screen is drawn: zoomed in, most of the traffic is off it.
	var margin := 120.0 / zoom
	var seen := Rect2(to_world(Vector2.ZERO), size / zoom).grow(margin)
	for car in _cars:
		var at := _car_units(car)
		if seen.has_point(world(at.x, at.y)):
			_gap_movers[_mover_gap(at)].append([at.x + at.y, car, 0])
	for w in _walkers:
		var at := _walker_units(w)
		if seen.has_point(world(at.x, at.y)):
			_gap_movers[_mover_gap(at)].append([at.x + at.y, w, 1])
	for w in citizens.walkers:
		if w["state"] == "ride" or w["gone"] or orders.is_out(w["pid"]):
			continue
		var at: Vector2 = w["pos"]
		if seen.has_point(world(at.x, at.y)):
			var sort_at: Vector2 = w.get("sort_at", at)   ## stepping through a door: sorted as if still at it
			_gap_movers[_mover_gap(sort_at)].append([sort_at.x + sort_at.y, w, 4])
	orders.each_mover(func(at: Vector2, m: Dictionary, moving: bool):
		if seen.has_point(world(at.x, at.y)):
			_gap_movers[_mover_gap(at)].append([at.x + at.y, m, 7 if moving else 8]))
	stage.each_mover(func(at: Vector2, m: Dictionary):
		_gap_movers[_mover_gap(at)].append([at.x + at.y, m, 9]))
	# Deck cars are drawn MOTOR_H above their ground point, so they are culled
	# by where they appear (by their ground point, the ones near the bottom of
	# the screen vanished). Cars that overlap on screen go in one gap, the
	# nearer drawn last, so a car in the far lane never paints over the near one.
	var deck_cars := []
	for car in motorway.cars:
		var at := motorway.car_units(car)
		if seen.has_point(world(at.x, at.y) - Vector2(0, MOTOR_H)):
			var srt := motorway.car_sort(car)
			deck_cars.append([srt[1], car, mini(srt[0], gaps - 1), world(at.x, at.y)])
	deck_cars.sort_custom(func(a, b): return a[0] < b[0])
	var reach_x := UNIT_W * CAR_WIDTH
	var reach_y := UNIT_H * 0.6
	for i in deck_cars.size():
		var c: Array = deck_cars[i]
		for j in i:
			var d: Array = deck_cars[j]       ## farther than c
			if d[2] > c[2] and absf(d[3].x - c[3].x) < reach_x and absf(d[3].y - c[3].y) < reach_y:
				c[2] = d[2]
		_gap_movers[c[2]].append([c[0], c[1], 6])
	var fresh := _sort_statics(seen, gaps)
	var moved := seen != _seen_last
	_seen_last = seen
	var busy := {}
	for k in gaps:
		var list: Array = _gap_movers[k]
		if list.is_empty() and _gap_static[k].is_empty():
			continue
		if list.size() > 1:
			list.sort_custom(func(a, b): return a[0] < b[0])
		# busy: true while a car, walker or light is in it, false for props alone.
		# A gap that had traffic last frame redraws once more, or the car that
		# just left it would stay frozen there (the "popping" cars).
		busy[k] = _gap_signals.has(k) or _has_mover(list)
		if busy[k] or (moved and not list.is_empty()) or not _gap_busy.has(k) or _gap_busy[k]:
			_gap_layers[k].queue_redraw()
	for k in _gap_busy:
		if not busy.has(k) and k < gaps:
			_gap_layers[k].queue_redraw()   ## emptied: clear what it drew last frame
	_gap_busy = busy
	if fresh:
		for layer in _gap_layers:
			layer.queue_redraw()


## The street furniture that shares the gaps with the traffic but never moves:
## trees, lamps, benches, tram wires, the motorway's deck and piers, traffic
## lights. Sorted into gaps once and kept until the screen leaves that part of
## the map (in steps of STATIC_STEP), so a frame only sorts what moves; the two
## lists are merged as they are drawn. Returns true when it sorted them again.
const STATIC_STEP := 128.0          ## world px
func _sort_statics(seen: Rect2, gaps: int) -> bool:
	var props := _props()
	var wires := _overhead()
	var deck := motorway.items()
	var lights := _signal_list()
	var made_from := [grid.get_instance_id(), props.size(), wires.size(), deck.size(), lights.size(), gaps]
	var lo := (seen.position / STATIC_STEP).floor() * STATIC_STEP
	var hi := (seen.end / STATIC_STEP).ceil() * STATIC_STEP
	var part := Rect2(lo, hi - lo)
	if made_from == _static_for and part == _static_seen:
		return false
	if made_from != _static_for:
		_static_for = made_from
		_static_all.clear()
		for prop in props:
			var g: int = prop.get("gap", -1)
			if g >= 0:
				var at: Vector2 = prop["at"]
				_static_all.append([mini(g, gaps - 1), [at.x + at.y, prop, 2], Rect2(world(at.x, at.y), Vector2.ZERO).grow(UNIT_W * 1.5)])
		for item: Array in wires:
			_static_all.append([mini(item[0], gaps - 1), [item[1], item[2], 5 if item[2].has("tex") else 2], item[3]])
		for item: Array in deck:
			_static_all.append([mini(item[0], gaps - 1), [item[1], item[2], 5], item[3]])
		# a light's post on two corners of each lit junction, one for each direction
		for j: Vector2i in lights:
			for axis in 2:
				var at := _signal_at(j, axis)
				_static_all.append([_mover_gap(at), [at.x + at.y, [j, axis, at], 3], Rect2(world(at.x, at.y), Vector2.ZERO).grow(UNIT_W)])
		_static_all.sort_custom(func(a, b): return a[1][0] < b[1][0])
	_static_seen = part
	_gap_signals.clear()
	_gap_static.resize(gaps)
	for k in gaps:
		_gap_static[k] = []
	for e: Array in _static_all:
		if part.intersects(e[2], true):
			_gap_static[e[0]].append(e[1])
			if e[1][2] == 3:
				_gap_signals[e[0]] = true
	return true


## Where junction j's light for traffic along axis stands: on the corner to
## the right of the traffic it faces, right at the kerb (the footpaths lie
## inside each street's width, so the kerb is a footpath's width in from its edge).
const SIGNAL_KERB := 0.07           ## lots back from the kerb line, so the post stands on the kerbstone
func _signal_at(j: Vector2i, axis: int) -> Vector2:
	var fu := _foot(j.x) - SIGNAL_KERB
	var fv := _foot(j.y) - SIGNAL_KERB
	var u0 := _ls[j.x] + fu
	var u1 := _ls[j.x] + _lw[j.x] - fu
	var v0 := _ls[j.y] + fv
	var v1 := _ls[j.y] + _lw[j.y] - fv
	return Vector2(u1, v0) if axis == 0 else Vector2(u0, v1)


func _draw_signal(item: Array) -> void:
	var state := _signal(item[0], item[1])
	if state < 0 or _signal_tex.size() < 3:
		return
	var at: Vector2 = item[2]
	var p := world(at.x, at.y)
	var tex := _signal_tex[state]
	var h := SIGNAL_H
	var w := tex.get_width() * h / tex.get_height()
	var top := Vector2(p.x - w * 0.5, p.y - h * 0.97)
	_blit(tex, Rect2(top, Vector2(w, h)), false, _amb(Color.WHITE))
	var lights: float = mood["lights"]
	if lights > 0.05:
		var lamp := top + Vector2(w, h) * _signal_lamp[state]
		var c: Color = [Color(0.3, 1.0, 0.5), Color(1.0, 0.75, 0.2), Color(1.0, 0.25, 0.15)][state]
		var g := Vector2(w, w) * 1.4
		_c.draw_texture_rect(_glow, Rect2(lamp - g, g * 2.0), false, Color(c.r, c.g, c.b, 0.6 * lights))


static func _has_mover(list: Array) -> bool:
	for m in list:
		if m[2] != 8:
			return true
	return false


func _draw_gap(i: int) -> void:
	_c = _gap_layers[i]
	if grid == null or not traffic or i >= _gap_movers.size() or i >= _gap_static.size():
		return
	var fixed: Array = _gap_static[i]
	var n := 0
	for m: Array in _gap_movers[i]:
		while n < fixed.size() and fixed[n][0] <= m[0]:
			_draw_in_gap(fixed[n])
			n += 1
		_draw_in_gap(m)
	while n < fixed.size():
		_draw_in_gap(fixed[n])
		n += 1


func _draw_in_gap(m: Array) -> void:
	match m[2]:
		2: _draw_prop(m[1])
		0: _draw_car(m[1])
		1: _draw_walker(m[1])
		4: citizens.draw_walker(m[1])
		6: motorway.draw_car(m[1])
		3: _draw_signal(m[1])
		7, 8: orders.draw_mover(m[1])
		9: stage.draw_mover(m[1])
		5: _blit(m[1]["tex"], m[1]["rect"], m[1]["flip"], _amb(shade(m[1].get("light", 1.0))))


## A diagonal's own layer: the street props in the gap behind it. Its blocks
## are child items, drawn after (over) these.
func _draw_band(i: int) -> void:
	_c = _band_layers[i]           ## its street props moved into the gap layers, sorted with the traffic


func _draw_tail() -> void:
	_c = _tail_layer               ## (its props are drawn by the last gap layer now)


## One block's buildings and courtyard, back to front.
func _draw_block_item(block: Block) -> void:
	_c = _block_items.get(block.block_id)
	if grid == null or _c == null:
		return
	bands_drawn += 1
	_in_band = true
	var lots := []
	for prop in _props():
		if prop.get("block") == block:
			lots.append([prop["depth"] - (0.0 if prop.get("park", false) else 2.0), null, prop])   ## courtyard: before the front lots
	for k in range(mini(RING.size(), block.businesses.size())):
		var lot := _lot_units(block, k)
		lots.append([lot.x + lot.y, block, k])
	lots.sort_custom(func(a, b): return a[0] < b[0])
	for e in lots:
		if e[1] == null:
			_draw_prop(e[2])
		else:
			_draw_building(e[1], e[2], _double_clip(e[1]), block)
	if block.shape == Block.Shape.ANNEX:
		var anchor: Block = grid.blocks.get(block.partner_id)
		if anchor != null and not anchor.businesses.is_empty():
			_draw_building(anchor, 0, _double_clip(block), block)
	_in_band = false


## The double block's building is drawn in two vertical slices, each in the
## depth band of the block it stands on, so traffic in front of either half
## sorts right. Returns the screen-x range (world px) this block draws.
func _double_clip(block: Block) -> Vector2:
	if block.shape != Block.Shape.DOUBLE and block.shape != Block.Shape.ANNEX:
		return Vector2(-INF, INF)
	var anchor: Block = block if block.shape == Block.Shape.DOUBLE else grid.blocks.get(block.partner_id)
	var annex: Block = grid.blocks.get(anchor.partner_id) if anchor != null else null
	if anchor == null or annex == null:
		return Vector2(-INF, INF)
	var cut: float
	var anchor_right: bool
	if anchor.grid_x != annex.grid_x:     ## side by side along u: the anchor is to the right
		cut = world(_street_mid(anchor.grid_x), _origin(anchor).y + 3.0).x
		anchor_right = true
	else:                                  ## along v: the anchor (further +v) is to the left
		cut = world(_origin(anchor).x + 3.0, _street_mid(anchor.grid_y)).x
		anchor_right = false
	var right := (block == anchor) == anchor_right
	return Vector2(cut, INF) if right else Vector2(-INF, cut)


func _draw_edges_layer() -> void:
	_c = _edges_layer
	if grid == null:
		return
	_draw_territory_edges()


func _draw_screen_layer() -> void:
	_c = _screen_layer
	if grid == null:
		return
	_draw_markers()
	orders.draw_badges(_c)
	stage.draw_badges(_c)
	_draw_hover_citizen()
	if _toast_left > 0.0:
		var a := clampf(_toast_left, 0.0, 1.0)
		var text := _toast + "   (M: next mood)"
		var tw := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var at := Vector2((size.x - hud_right - tw) * 0.5, hud_top + 44)
		_c.draw_rect(Rect2(at + Vector2(-14, -28), Vector2(tw + 28, 40)), Color(0, 0, 0, 0.6 * a))
		_c.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.9, 0.7, a))


## Who the person under the mouse is and where they're going.
func _step_hover(delta: float) -> void:
	_hover_wait -= delta
	if _hover_wait > 0.0 and _hover_citizen.is_empty():
		return
	_hover_wait = 0.12
	var was := _hover_citizen
	_hover_citizen = {}
	var m := get_local_mouse_position()
	if zoom >= 0.45 and not target_mode and Rect2(Vector2.ZERO, size).has_point(m):
		_hover_citizen = citizens.walker_at(to_world(m), 14.0 / zoom + 4.0)
	if not _hover_citizen.is_empty() or not was.is_empty():
		redraw_screen()


func _draw_hover_citizen() -> void:
	if _hover_citizen.is_empty() or _hover_citizen.get("gone", true):
		return
	var at: Vector2 = _hover_citizen["pos"]
	var p := to_screen(world(at.x, at.y)) - Vector2(0, CityCitizens.CELL_H * zoom + 8.0)
	var lines := citizens.describe(_hover_citizen).split("\n")
	var fs := 15
	var wd := 0.0
	for l in lines:
		wd = maxf(wd, _font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var box := Rect2(p - Vector2(wd * 0.5 + 8, lines.size() * 18 + 6), Vector2(wd + 16, lines.size() * 18 + 8))
	_c.draw_rect(box, Color(0.08, 0.06, 0.05, 0.82))
	_c.draw_rect(box, Color(0.85, 0.7, 0.45, 0.8), false, 1.0)
	for i in lines.size():
		_c.draw_string(_font, box.position + Vector2(8, 18 + i * 18), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				Color(1, 0.93, 0.8) if i == 0 else Color(0.85, 0.8, 0.7))


## Drawn in plain colours: the layer's modulate applies the mood's light, so
## changing mood never re-records the streets.
## Streets, junctions, pavements and squares, all painted with pieces from
## the Gemini road sheet (assets/art/ground, see tools/make_ground.py).
func _draw_ground() -> void:
	var n := _span()
	var count := maxi(grid.width, grid.height)
	var span := ROAD_KERB.y - ROAD_KERB.x
	# Flags under the junctions only, where a piece's rounded corners leave gaps;
	# everything else is covered by pavements and streets, and painting the
	# whole map underneath as well cost a full screen of extra fill.
	_pass = 0
	for ju in range(count + 1):
		for jv in range(count + 1):
			_paint(_ls[ju] - 0.1, _ls[jv] - 0.1, _lw[ju] + 0.2, _lw[jv] + 0.2, "flags", COBBLE)
	outskirts.draw_ground()
	_draw_harbour_ground()
	# Pavements round every block, then the yard in the middle.
	for block: Block in grid.blocks.values():
		var o := _origin(block)
		_pass = 1
		_paint(o.x - WALK - 0.06, o.y - WALK - 0.06, 3 + (WALK + 0.06) * 2, 3 + (WALK + 0.06) * 2, "slabs", KERB)
		if block.shape == Block.Shape.PARK:
			_draw_park_ground(block)
			continue
		if block.shape != Block.Shape.STREET:
			continue                    ## a big building's sprite brings its own ground
		_pass = 2
		var yard_mat := "grass" if _green_yard(block) else ("yard" if (block.grid_x + block.grid_y) % 2 == 0 else "cinder")
		_quad(o.x + 1, o.y + 1, 1, 1, yard_mat, (block.grid_x * 3 + block.grid_y) % 4)
		# Alleys: the ground between a block's buildings and round its yard sits in
		# deep shade, so the walls stand out and the backs of blocks read as dark lanes.
		_pass = 3
		var dim := Color(0.0, 0.0, 0.03, ALLEY_SHADE)
		_quad_add("alley", null, _diamond(o.x + 0.06, o.y + 0.06, 2.88, 2.88), _cols4(dim), PackedVector2Array())
		var deep := Color(0.0, 0.0, 0.03, ALLEY_SHADE * 0.6)
		_quad_add("alley", null, _diamond(o.x + 0.9, o.y + 0.9, 1.2, 1.2), _cols4(deep), PackedVector2Array())
	# Streets between junctions: the road piece (kerbs, centre line) fitted to the
	# street's width; side streets get granite setts laid between their kerbs.
	for k in range(count + 1):
		var a := _ls[k]
		var w := _lw[k]
		var piece := w / span
		var x0 := a - ROAD_KERB.x * piece
		for seg in range(count):
			var t0 := _ls[seg] + _lw[seg]
			var t1 := _ls[seg + 1]
			for along_v in [true, false]:
				var axis := 1 if along_v else 0
				if not street_open(axis, k, seg):
					# paved over: a brick square edged with flags
					_pass = 3
					_strip(along_v, a - 0.04, a + w + 0.04, t0 - WALK, t1 + WALK, "flags", 0.0, (w + 0.08) / 0.8, 0.8)
					_pass = 4
					_strip(along_v, a + 0.1, a + w - 0.1, t0 - WALK + 0.1, t1 + WALK - 0.1, "plaza", 0.0, (w - 0.2) / 0.7, 0.7)
					continue
				_pass = 5
				_strip(along_v, x0, x0 + piece, t0, t1, "road", 0.0, 1.0, piece)
				if not is_avenue(k):
					_pass = 6
					_setts(along_v, a, w, t0, t1)
	# Junctions: zebra crossings where an avenue meets a busy junction, plain ones elsewhere.
	for ju in range(count + 1):
		for jv in range(count + 1):
			var arms := _arms(ju, jv)
			_pass = 7
			if arms == 0:
				_paint(_ls[ju] - 0.04, _ls[jv] - 0.04, _lw[ju] + 0.08, _lw[jv] + 0.08, "flags", COBBLE)
				_pass = 8
				_paint(_ls[ju] + 0.1, _ls[jv] + 0.1, _lw[ju] - 0.2, _lw[jv] - 0.2, "plaza", COBBLE)
				_pass = 9
				var g := minf(_lw[ju], _lw[jv]) * 0.78
				_quad(_street_mid(ju) - g * 0.5, _street_mid(jv) - g * 0.5, g, g, "grass", (ju + jv) % 4)
				continue
			_junction_piece(ju, jv, arms)
	# Tram tracks down the middle of the avenues, through their junctions.
	_pass = 10
	var gauge := TRAM_TRACKS.y - TRAM_TRACKS.x
	var tw := TRACK_OFFSET * 2.0 / gauge
	for k in range(count + 1):
		if not is_avenue(k):
			continue
		var tx0 := _street_mid(k) - TRACK_OFFSET - TRAM_TRACKS.x * tw
		for along_v in [true, false]:
			var axis := 1 if along_v else 0
			var seg := 0
			while seg < count:
				if not street_open(axis, k, seg):
					seg += 1
					continue
				var first := seg
				while seg < count and street_open(axis, k, seg):
					seg += 1
				var t0 := 0.0 if first == 0 else _street_mid(first)
				var t1 := n if seg == count else _street_mid(seg)
				_strip(along_v, tx0, tx0 + tw, t0, t1, "tram", 0.0, 1.0, tw, 0.08)
	_pass = 11
	_draw_footpaths()
	_batch_flush()


## An open junction's ground piece, chosen by which streets leave it (inside
## the map or out in the outskirts).
func _junction_piece(ju: int, jv: int, arms: int) -> void:
	_pass = 7
	var span := ROAD_KERB.y - ROAD_KERB.x
	var avenue := is_avenue(ju) or is_avenue(jv)
	var set := _arm_set(ju, jv)
	if arms == 2 and set.has(-set[0]):
		# straight on (the cross street is paved over): carry the street through
		var along_v: bool = set[0].x == 0
		var line := ju if along_v else jv
		var cross := jv if along_v else ju
		var piece := line_width(line) / span
		var x0 := line_start(line) - ROAD_KERB.x * piece
		_strip(along_v, x0, x0 + piece, line_start(cross), line_start(cross) + line_width(cross), "road", 0.0, 1.0, piece)
		if not is_avenue(line):
			_pass = 8
			_setts(along_v, line_start(line), line_width(line), line_start(cross), line_start(cross) + line_width(cross))
	elif avenue and arms == 4:
		_junction(ju, jv, "junction")
	elif avenue and arms == 3 and _turns_for("t-junction", set) >= 0:
		_piece(ju, jv, "t-junction", _turns_for("t-junction", set))
	elif avenue and arms == 2 and _turns_for("corner", set) >= 0:
		_piece(ju, jv, "corner", _turns_for("corner", set))
	elif not avenue and maxf(line_width(ju), line_width(jv)) > SIDE_W * 1.25:
		# a wide side street (under the motorway): the junction pieces are drawn
		# for a square crossing and would stretch, so carry its setts through
		var along_v := line_width(ju) >= line_width(jv)
		var line := ju if along_v else jv
		var cross := jv if along_v else ju
		var piece := line_width(line) / span
		var x0 := line_start(line) - ROAD_KERB.x * piece
		_strip(along_v, x0, x0 + piece, line_start(cross), line_start(cross) + line_width(cross), "road", 0.0, 1.0, piece)
		_pass = 8
		_setts(along_v, line_start(line), line_width(line), line_start(cross), line_start(cross) + line_width(cross))
	elif not avenue and arms == 2 and _turns_for("setts-corner", set) >= 0:
		_piece(ju, jv, "setts-corner", _turns_for("setts-corner", set))
	elif not avenue:
		_piece(ju, jv, "setts-cross", 0)
	else:
		_junction(ju, jv, "junction-plain")


## A park: lawn edge to edge inside the railings, gravel paths from a gate in
## the middle of each side to a round in the middle (where the statue,
## fountain or bandstand stands).
func _draw_park_ground(block: Block) -> void:
	var o := _origin(block)
	_pass = 2
	_paint(o.x, o.y, 3, 3, "grass", GRASS)
	_pass = 3
	_paint(o.x + 1.32, o.y, 0.36, 3, "flags", COBBLE)
	_paint(o.x, o.y + 1.32, 3, 0.36, "flags", COBBLE)
	_paint(o.x + 0.95, o.y + 0.95, 1.1, 1.1, "flags", COBBLE)
	_pass = 4
	for c in [Vector2(0.95, 0.95), Vector2(1.83, 0.95), Vector2(0.95, 1.83), Vector2(1.83, 1.83)]:
		_paint(o.x + c.x, o.y + c.y, 0.22, 0.22, "grass", GRASS)     ## round off the corners of the middle


const WATER_DEEP := Color(0.10, 0.17, 0.21)
const WATER_NEAR := Color(0.16, 0.25, 0.28)
const WATER_TINT := Color(0.62, 0.68, 0.72)   ## far water darkens to this tint of ground/water.png
const WATER_REACH := 9.6            ## lots of open water beyond the quay, to the far shore
const QUAY := 0.32                  ## stone quay between the water and the waterfront street
const PIER_W := 0.62
const PIER_LEN := 2.9


## Piers along the waterfront: one off every dock block, and a long wharf along
## the pier warehouse. [u0, u1, v0, v1] each (v0 is the far, water end).
func harbour_piers() -> Array:
	var out := []
	for x in grid.width:
		var b := grid.get_block(x, 0)
		if b == null or b.zone != "docks":
			continue
		var o := _origin(b)
		if b.shape == Block.Shape.DOUBLE and grid.blocks.has(b.partner_id):
			var annex: Block = grid.blocks[b.partner_id]
			out.append([_origin(annex).x + 0.2, o.x + 2.8, -QUAY - 1.15, -QUAY, "wharf"])
		elif b.shape == Block.Shape.STREET or b.shape == Block.Shape.LANDMARK:
			out.append([o.x + 1.5 - PIER_W * 0.5, o.x + 1.5 + PIER_W * 0.5, -QUAY - PIER_LEN, -QUAY, "pier"])
	return out


## Water behind the waterfront (the -v edge), the stone quay, and timber piers.
func _draw_harbour_ground() -> void:
	var n := _span()
	var u0 := -out_reach() - 1.0        ## on into the dark either side
	var u1 := n + out_reach() + 1.0
	_pass = 0
	var steps := 5
	for i in steps:
		var a := -WATER_REACH + WATER_REACH * i / steps
		var b := -WATER_REACH + WATER_REACH * (i + 1) / steps
		var ca := WATER_DEEP.lerp(WATER_NEAR, float(i) / steps)
		var cb := WATER_DEEP.lerp(WATER_NEAR, float(i + 1) / steps)
		var water: Texture2D = _ground_tex.get("water")
		if water != null:
			## the painted harbour water (ground/water.png), darker further out
			var t: float = GROUND_TILE["water"]
			var ta := WATER_TINT.lerp(Color.WHITE, float(i) / steps)
			var tb := WATER_TINT.lerp(Color.WHITE, float(i + 1) / steps)
			var uvs := PackedVector2Array([Vector2(u0, a) / t, Vector2(u1, a) / t, Vector2(u1, b) / t, Vector2(u0, b) / t])
			_quad_add("water-tex", water, _diamond(u0, a, u1 - u0, b - a), PackedColorArray([ta, ta, tb, tb]), uvs)
		else:
			_quad_add("water", null, _diamond(u0, a, u1 - u0, b - a), PackedColorArray([ca, ca, cb, cb]), PackedVector2Array())
	var rng := RandomNumberGenerator.new()
	rng.seed = 1919
	for i in (0 if _ground_tex.has("water") else 140):    ## a few lighter ripples on the flat-colour swell
		var u := rng.randf_range(u0, u1)
		var v := rng.randf_range(-WATER_REACH + 0.3, -QUAY - 0.3)
		var l := rng.randf_range(0.3, 0.9)
		var c := Color(0.55, 0.65, 0.68, rng.randf_range(0.06, 0.14))
		_quad_add("ripple", null, _diamond(u, v, l, 0.025), _cols4(c), PackedVector2Array())
	# quay: a stone wall face dropping to the water, then its flagged top
	_pass = 1
	var wall := Color(0.30, 0.28, 0.26)
	_quad_add("quay-wall", null, PackedVector2Array([world(u0, -QUAY), world(u1, -QUAY), world(u1, -QUAY) + Vector2(0, 9), world(u0, -QUAY) + Vector2(0, 9)]),
			_cols4(wall), PackedVector2Array())
	_pass = 2
	_paint(u0, -QUAY, u1 - u0, QUAY, "flags", COBBLE)
	# piers: timber decks on piles, side faces down to the water, planks across
	for pier: Array in harbour_piers():
		var a: float = pier[0]
		var b: float = pier[1]
		var v0: float = pier[2]
		var v1: float = pier[3]
		_pass = 1
		var side := Color(0.22, 0.17, 0.12)
		_quad_add("pier-side", null, PackedVector2Array([world(b, v0), world(b, v1), world(b, v1) + Vector2(0, 7), world(b, v0) + Vector2(0, 7)]),
				_cols4(side), PackedVector2Array())
		_quad_add("pier-side", null, PackedVector2Array([world(a, v0), world(b, v0), world(b, v0) + Vector2(0, 7), world(a, v0) + Vector2(0, 7)]),
				_cols4(side.darkened(0.2)), PackedVector2Array())
		var t := v0 + 0.35
		while t < v1 - 0.1:                ## piles under the deck edge
			_quad_add("pier-side", null, PackedVector2Array([world(b, t), world(b, t + 0.05), world(b, t + 0.05) + Vector2(0, 13), world(b, t) + Vector2(0, 13)]),
					_cols4(Color(0.15, 0.12, 0.09)), PackedVector2Array())
			t += 0.5
		_pass = 3
		_quad_add("pier", null, _diamond(a, v0, b - a, v1 - v0), _cols4(Color(0.43, 0.34, 0.25)), PackedVector2Array())
		_pass = 4
		if pier[4] == "pier":
			var p := v0 + 0.06
			while p < v1:
				_quad_add("plank", null, _diamond(a, p, b - a, 0.018), _cols4(Color(0.3, 0.23, 0.17, 0.7)), PackedVector2Array())
				p += 0.12
		else:
			var p := a + 0.06
			while p < b:
				_quad_add("plank", null, _diamond(p, v0, 0.018, v1 - v0), _cols4(Color(0.3, 0.23, 0.17, 0.7)), PackedVector2Array())
				p += 0.12
		for f in [0.15, 0.5, 0.85]:          ## bollards
			var bu: float = lerpf(a, b, f) if pier[4] == "wharf" else b - 0.06
			var bv: float = v0 + 0.08 if pier[4] == "wharf" else lerpf(v0, v1, f)
			_quad_add("bollard", null, _diamond(bu - 0.035, bv - 0.035, 0.07, 0.07), _cols4(Color(0.08, 0.08, 0.08)), PackedVector2Array())


## An open street on line k (u-line if along_v, else v-line) from t0 to t1:
## the road piece fitted to its kerbs, with setts laid on a side street.
func _road_seg(along_v: bool, k: int, t0: float, t1: float) -> void:
	var a := line_start(k)
	var w := line_width(k)
	var piece := w / (ROAD_KERB.y - ROAD_KERB.x)
	var x0 := a - ROAD_KERB.x * piece
	_pass = 5
	_strip(along_v, x0, x0 + piece, t0, t1, "road", 0.0, 1.0, piece)
	if not is_avenue(k):
		_pass = 6
		_setts(along_v, a, w, t0, t1)


func _foot(k: int) -> float:
	return FOOT_AVENUE if is_avenue(k) else FOOT_SIDE


## A footpath with its kerb along each side of every block that faces an open
## street, and a rounded kerb at each corner where two open streets meet. A
## corner beside a paved-over street just carries the open street's footpath on.
func _draw_footpaths() -> void:
	for block: Block in grid.blocks.values():
		var o := _origin(block)
		var gx := block.grid_x
		var gy := block.grid_y
		var mv := street_open(0, gy, gx)       ## -v side
		var pv := street_open(0, gy + 1, gx)   ## +v side
		var mu := street_open(1, gx, gy)       ## -u side
		var pu := street_open(1, gx + 1, gy)   ## +u side
		_footpaths_round(o, gx, gy, mv, pv, mu, pu)


## The footpaths round block cell (gx, gy) with its near corner at o, on the
## sides whose street is open (the outskirts' blocks use this too).
func _footpaths_round(o: Vector2, gx: int, gy: int, mv: bool, pv: bool, mu: bool, pu: bool) -> void:
	var fu0 := _foot(gx)
	var fu1 := _foot(gx + 1)
	var fv0 := _foot(gy)
	var fv1 := _foot(gy + 1)
	if mv:
		_strip(false, o.y - fv0, o.y, o.x, o.x + 3.0, "footpath-mv", 0.0, 1.0, fv0 * FOOT_PERIOD_FAR)
	if pv:
		_strip(false, o.y + 3.0, o.y + 3.0 + fv1, o.x, o.x + 3.0, "footpath-pv", 1.0, 0.0, fv1 * FOOT_PERIOD_NEAR)
	if mu:
		_strip(true, o.x - fu0, o.x, o.y, o.y + 3.0, "footpath-mu", 0.0, 1.0, fu0 * FOOT_PERIOD_FAR)
	if pu:
		_strip(true, o.x + 3.0, o.x + 3.0 + fu1, o.y, o.y + 3.0, "footpath-pu", 1.0, 0.0, fu1 * FOOT_PERIOD_NEAR)
	# corners: [open along u?, open along v?, square, corner art, u-street strip, v-street strip]
	_foot_corner(mv, mu, Rect2(o.x - fu0, o.y - fv0, fu0, fv0), "footpath-top",
			["footpath-mv", false, o.y - fv0, o.y, 0.0, 1.0, fv0 * FOOT_PERIOD_FAR],
			["footpath-mu", true, o.x - fu0, o.x, 0.0, 1.0, fu0 * FOOT_PERIOD_FAR])
	_foot_corner(mv, pu, Rect2(o.x + 3.0, o.y - fv0, fu1, fv0), "footpath-right",
			["footpath-mv", false, o.y - fv0, o.y, 0.0, 1.0, fv0 * FOOT_PERIOD_FAR],
			["footpath-pu", true, o.x + 3.0, o.x + 3.0 + fu1, 1.0, 0.0, fu1 * FOOT_PERIOD_NEAR])
	_foot_corner(pv, mu, Rect2(o.x - fu0, o.y + 3.0, fu0, fv1), "footpath-left",
			["footpath-pv", false, o.y + 3.0, o.y + 3.0 + fv1, 1.0, 0.0, fv1 * FOOT_PERIOD_NEAR],
			["footpath-mu", true, o.x - fu0, o.x, 0.0, 1.0, fu0 * FOOT_PERIOD_FAR])
	_foot_corner(pv, pu, Rect2(o.x + 3.0, o.y + 3.0, fu1, fv1), "footpath-bottom",
			["footpath-pv", false, o.y + 3.0, o.y + 3.0 + fv1, 1.0, 0.0, fv1 * FOOT_PERIOD_NEAR],
			["footpath-pu", true, o.x + 3.0, o.x + 3.0 + fu1, 1.0, 0.0, fu1 * FOOT_PERIOD_NEAR])


## One block corner (sq, in lots). u_open: the street along u beside it is open
## (its footpath is u_strip: [art, along_v, a, b, tx0, tx1, period]); likewise v.
func _foot_corner(u_open: bool, v_open: bool, sq: Rect2, art: String, u_strip: Array, v_strip: Array) -> void:
	if u_open and v_open:
		_quad(sq.position.x, sq.position.y, sq.size.x, sq.size.y, art)
	elif u_open:
		_strip(false, u_strip[2], u_strip[3], sq.position.x, sq.end.x, u_strip[0], u_strip[4], u_strip[5], u_strip[6])
	elif v_open:
		_strip(true, v_strip[2], v_strip[3], sq.position.y, sq.end.y, v_strip[0], v_strip[4], v_strip[5], v_strip[6])


## About a third of the inner yards are planted; the rest are bare (racket sites).
func _green_yard(block: Block) -> bool:
	return ((block.grid_x * 5 + block.grid_y * 3) % 3) == 0


## Is the street on this line, beside block number seg, open to traffic?
## Off the edge of the map counts as closed.
func street_open(axis: int, line: int, seg: int) -> bool:
	_plan_streets()
	var count := maxi(grid.width, grid.height)
	if seg < 0 or seg >= count or line < 0 or line > count:
		return false
	return not _closed.has(Vector3i(axis, line, seg))


## How many streets leave junction (jx, jy).
func _arms(jx: int, jy: int) -> int:
	return int(road_open(0, jy, jx)) + int(road_open(0, jy, jx - 1)) + int(road_open(1, jx, jy)) + int(road_open(1, jx, jy - 1))


## Mostly a regular grid, with a few superblocks: clusters of 2x2 or 2x3
## blocks whose inner streets are paved over as cobbled squares. Never the
## outer ring, and never so a junction is left a dead end (one street).
func _plan_streets() -> void:
	if _closed_for == grid:
		return
	_closed_for = grid
	_closed.clear()
	_built_over.clear()
	var count := maxi(grid.width, grid.height)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1923
	var taken := {}
	# The double block's building stands on the street between its two halves.
	for block: Block in grid.blocks.values():
		if block.shape != Block.Shape.DOUBLE or not grid.blocks.has(block.partner_id):
			continue
		var annex: Block = grid.blocks[block.partner_id]
		var key := Vector3i(1, block.grid_x, block.grid_y) if annex.grid_x != block.grid_x else Vector3i(0, block.grid_y, block.grid_x)
		_closed[key] = true
		_built_over[key] = true
	for block: Block in grid.blocks.values():
		if block.shape != Block.Shape.STREET:
			taken[Vector2i(block.grid_x, block.grid_y)] = true    ## squares only among ordinary blocks
	# One cobbled square (a cluster of blocks with its inner streets paved over);
	# the parks are the city's green now.
	var clusters := 0
	var tries := 0
	while clusters < 1 and tries < 200:
		tries += 1
		var cw := 2 + int(rng.randf() < 0.4)
		var ch := 2 if cw == 3 else 2 + int(rng.randf() < 0.3)
		var x0 := rng.randi_range(0, count - cw)
		var y0 := rng.randi_range(0, count - ch)
		var free := true
		for x in range(x0 - 1, x0 + cw + 1):          ## keep a street between clusters
			for y in range(y0 - 1, y0 + ch + 1):
				if taken.has(Vector2i(x, y)):
					free = false
		if not free:
			continue
		var keys: Array[Vector3i] = []
		if y0 < grid.motorway_line and y0 + ch > grid.motorway_line:
			continue                                 ## never pave over the street under the motorway
		for x in range(x0, x0 + cw):
			for y in range(y0 + 1, y0 + ch):
				keys.append(Vector3i(0, y, x))       ## street along u between rows y-1 and y
		for y in range(y0, y0 + ch):
			for x in range(x0 + 1, x0 + cw):
				keys.append(Vector3i(1, x, y))       ## street along v between columns x-1 and x
		for key in keys:
			_closed[key] = true
		var ok := true
		for ju in range(x0, x0 + cw + 1):
			for jv in range(y0, y0 + ch + 1):
				if _arms(ju, jv) == 1:
					ok = false
		if not ok:
			for key in keys:
				_closed.erase(key)
			continue
		for x in range(x0, x0 + cw):
			for y in range(y0, y0 + ch):
				taken[Vector2i(x, y)] = true
		clusters += 1


func _block_poly(block: Block, grow: float) -> PackedVector2Array:
	var u0 := _origin(block).x - grow
	var v0 := _origin(block).y - grow
	return _diamond(u0, v0, 3 + grow * 2.0, 3 + grow * 2.0)


## Owned ground is painted in the gang's colour with rounded borders that wrap
## the buildings it controls (TerritoryPaint + territory_paint.gdshader).
func _draw_territory_wash() -> void:
	_turf.draw(_c, self)


func _draw_block_highlights() -> void:
	var px := 1.0 / zoom
	for block: Block in grid.blocks.values():
		var poly := _block_poly(block, WALK + 0.08)
		poly.append(poly[0])
		if block_tint.has(block.block_id):
			_c.draw_colored_polygon(_block_poly(block, WALK + 0.08), block_tint[block.block_id])
		if block.block_id == focus_block_id:
			_c.draw_colored_polygon(_block_poly(block, WALK + 0.08), Color(1, 1, 0.3, 0.18))
			_c.draw_polyline(poly, Color(1, 1, 0.3), 3.0 * px)
		elif block_aim and selected_ids.has(block.block_id):
			_c.draw_polyline(poly, Color.WHITE, 2.5 * px)
		elif block_aim and block.block_id == hot_block_id:
			_c.draw_polyline(poly, Color(1, 1, 1, 0.45), 1.5 * px)
		if marked_blocks.has(block.block_id):
			var top := world(_origin(block).x, _origin(block).y)
			_c.draw_colored_polygon(PackedVector2Array([top, top + Vector2(0, -34), top + Vector2(22, -27), top + Vector2(0, -20)]), Color(1, 0.9, 0.2))
			_c.draw_line(top, top + Vector2(0, -34), Color(0.1, 0.1, 0.1), 2.0)


## Trees, benches and lamps along the paved-over streets (seeded, so they stay put).
func _props() -> Array:
	if _props_for == grid:
		return _prop_list
	_props_for = grid
	_prop_list.clear()
	_plan_streets()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1929
	for key: Vector3i in _closed:
		if _built_over.has(key):
			continue
		var a := _street_mid(key.y)
		var b := _bs(key.z)
		# Two rows of trees along the square, with benches, lamps and planters between.
		for f in [0.3, 1.5, 2.7]:
			for side in [-0.38, 0.38]:
				var bit: String
				if f == 1.5:
					bit = PLAZA_BITS[rng.randi() % PLAZA_BITS.size()]
				else:
					bit = PLAZA_TREES[rng.randi() % PLAZA_TREES.size()]
				if not _tex.has(bit):
					continue
				var along: float = b + f
				var across: float = a + side * _lw[key.y] * 0.5
				var at := Vector2(along, across) if key.x == 0 else Vector2(across, along)
				var tree := bit.contains("tree")
				_prop_list.append({"art": bit, "at": at, "gap": _gap_of(at), "flip": rng.randf() < 0.5,
						"width": (0.46 * rng.randf_range(0.85, 1.15)) if tree else (0.13 if bit.contains("lamp") else 0.22),
						"foot": 0.9 if tree else 0.85, "shade": tree})
	var count := maxi(grid.width, grid.height)
	for ju in range(count + 1):
		for jv in range(count + 1):
			if _arms(ju, jv) != 0:
				continue
			var park: String = PARKS[rng.randi() % PARKS.size()]
			if not _tex.has(park):
				continue
			var at := Vector2(_street_mid(ju), _street_mid(jv))
			_prop_list.append({"art": park, "at": at, "gap": _gap_of(at), "flip": rng.randf() < 0.5,
					"width": minf(_lw[ju], _lw[jv]) * 0.95, "foot": 0.5})
	# Street trees: evenly planted along the avenues (boulevards), dotted along
	# side streets, and clustered in the planted inner yards.
	for block: Block in grid.blocks.values():
		var o := _origin(block)
		var gx := block.grid_x
		var gy := block.grid_y
		var edge := WALK * 0.5          ## in the pavement, clear of the kerb
		## each side of the block: the street line it faces, and where along it the kerb runs
		var sides := [[gy, func(t: float) -> Vector2: return Vector2(t, -edge)],
				[gx + 1, func(t: float) -> Vector2: return Vector2(3.0 + edge, t)],
				[gy + 1, func(t: float) -> Vector2: return Vector2(t, 3.0 + edge)],
				[gx, func(t: float) -> Vector2: return Vector2(-edge, t)]]
		for si in sides.size():
			var side: Array = sides[si]
			var line: int = side[0]
			var spot: Callable = side[1]
			if si % 2 == 0 and line == grid.motorway_line:
				continue                    ## no trees under the motorway deck
			if is_avenue(line):
				for t in [0.75, 2.25]:
					if rng.randf() < 0.75 and _tex.has(AVENUE_TREE):
						var at: Vector2 = o + spot.call(t)
						_prop_list.append({"art": AVENUE_TREE, "at": at, "gap": _gap_of(at), "flip": rng.randf() < 0.5,
								"width": 0.32 * rng.randf_range(0.92, 1.08), "foot": 0.9, "shade": true})
			else:
				for t in [1.0, 2.0]:
					if rng.randf() > 0.1:
						continue
					var tree: String = STREET_TREES[rng.randi() % STREET_TREES.size()]
					if not _tex.has(tree):
						continue
					var at: Vector2 = o + spot.call(t + rng.randf_range(-0.15, 0.15))
					_prop_list.append({"art": tree, "at": at, "gap": _gap_of(at), "flip": rng.randf() < 0.5,
							"width": 0.3 * rng.randf_range(0.85, 1.1), "foot": 0.9, "shade": true})
		# Street lamps on two opposite corners of every block.
		if _tex.has(LAMP):
			for corner: Vector2 in [Vector2(-WALK * 0.5, -WALK * 0.5), Vector2(3.0 + WALK * 0.5, 3.0 + WALK * 0.5)]:
				var lamp_at := o + corner
				_prop_list.append({"art": LAMP, "at": lamp_at, "gap": _gap_of(lamp_at), "flip": false, "width": 0.11, "foot": 0.97})
		if block.shape == Block.Shape.PARK:
			_park_props(block, rng)
			continue
		if _green_yard(block) and block.shape == Block.Shape.STREET:
			# a little shady garden: two to four trees round a bench or a hedge
			var spots := [Vector2(1.25, 1.3), Vector2(1.75, 1.35), Vector2(1.3, 1.75), Vector2(1.72, 1.72)]
			spots.shuffle()
			for i in rng.randi_range(1, 2):
				var tree: String = PLAZA_TREES[rng.randi() % PLAZA_TREES.size()]
				var spot: Vector2 = spots[i] + Vector2(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.06, 0.06))
				if _tex.has(tree):
					_prop_list.append({"art": tree, "at": o + spot, "band": gx + gy, "block": block, "depth": o.x + o.y + 3.0,
							"flip": rng.randf() < 0.5, "width": 0.4 * rng.randf_range(0.85, 1.15), "foot": 0.9, "shade": true})
			var bit: String = YARD_BITS[rng.randi() % YARD_BITS.size()]
			if _tex.has(bit):
				_prop_list.append({"art": bit, "at": o + Vector2(1.5, 1.5), "band": gx + gy, "block": block, "depth": o.x + o.y + 3.0,
						"flip": rng.randf() < 0.5, "width": 0.3 if bit.begins_with("vegetation/") else 0.2,
						"foot": 0.92 if bit.begins_with("vegetation/") else 0.8})
	_prop_list.sort_custom(func(p, q): return p["at"].x + p["at"].y < q["at"].x + q["at"].y)
	return _prop_list


var _rail_tex: Array = []          ## [piece along u, its start px, post, post foot px, image px per world px, piece along v, its start px]
const RAIL_K := 4.0
const RAIL_ART := "park/railing-u"     ## Gemini ironwork on a stone kerb, one RAIL_LEN piece running down-right
const RAIL_ART_V := "park/railing-v"   ## the same running down-left
const RAIL_POST := "park/railing-post"
const RAIL_POST_H := 20.0              ## world px: the gate posts stand a little above the railing


func _build_park_sprites() -> void:
	var paths := [ART + RAIL_ART + ".png", ART + RAIL_ART_V + ".png", ART + RAIL_POST + ".png"]
	if paths.all(func(p): return ResourceLoader.exists(p)):
		## the piece's ground line runs corner to corner, 4 px in from each end
		var u_img: Texture2D = load(paths[0])
		var v_img: Texture2D = load(paths[1])
		var post_img: Texture2D = load(paths[2])
		var su := u_img.get_size()
		var sv := v_img.get_size()
		var k := (su.x - 8.0) / (CityPlaceholders.RAIL_LEN * UNIT_W * 0.5)
		var post_k := post_img.get_height() / RAIL_POST_H
		_rail_tex = [_sprite(paths[0]), Vector2(4.0, su.y - 1.0 - (su.x - 8.0) * 0.5), _sprite(paths[2]),
				Vector2(post_img.get_width() * 0.5 * k / post_k, post_img.get_height() * 0.97 * k / post_k), k,
				_sprite(paths[1]), Vector2(sv.x - 4.0, sv.y - 1.0 - (sv.x - 8.0) * 0.5)]
		_rail_post_k = post_k
		return
	var piece := CityPlaceholders.railing()
	var post := CityPlaceholders.railing(true)
	_rail_tex = [_sprite_from(piece[0]), piece[1], _sprite_from(post[0]), post[1], RAIL_K]
	_rail_post_k = RAIL_K
var _rail_post_k := RAIL_K


## A park's trees, benches, lamps and its centrepiece, and the wrought-iron
## railing round it with a gate in the middle of each side.
func _park_props(block: Block, rng: RandomNumberGenerator) -> void:
	var o := _origin(block)
	var band := block.grid_x + block.grid_y
	var add := func(prop: Dictionary) -> void:
		prop["block"] = block
		prop["band"] = band
		prop["park"] = true
		prop["depth"] = prop["at"].x + prop["at"].y
		_prop_list.append(prop)
	var feature: String = PARKS[(block.grid_x * 7 + block.grid_y * 3) % PARKS.size()]
	if _tex.has(feature):
		add.call({"art": feature, "at": o + Vector2(1.5, 1.5), "flip": rng.randf() < 0.5, "width": 1.0, "foot": 0.5})
	for q in [Vector2(0.62, 0.62), Vector2(2.38, 0.62), Vector2(0.62, 2.38), Vector2(2.38, 2.38)]:
		var spots := [Vector2(-0.3, -0.25), Vector2(0.28, -0.3), Vector2(-0.25, 0.3), Vector2(0.3, 0.28), Vector2(0, 0)]
		spots.shuffle()
		for i in rng.randi_range(2, 3):
			var tree: String = PARK_TREES[rng.randi() % PARK_TREES.size()]
			if not _tex.has(tree):
				continue
			var at: Vector2 = o + q + spots[i] + Vector2(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.06, 0.06))
			add.call({"art": tree, "at": at, "flip": rng.randf() < 0.5, "width": 0.5 * rng.randf_range(0.85, 1.15),
					"foot": 0.9, "shade": true, "lush": true})
	for spot in [Vector2(1.5, 0.62), Vector2(2.38, 1.5), Vector2(1.5, 2.38), Vector2(0.62, 1.5)]:
		if _tex.has("sheet-07/bench") and rng.randf() < 0.8:
			var side := Vector2(0.27, 0) if spot.x == 1.5 else Vector2(0, 0.27)
			add.call({"art": "sheet-07/bench", "at": o + spot + side, "flip": spot.x != 1.5, "width": 0.2, "foot": 0.8})
	if _tex.has(LAMP):
		for spot in [Vector2(1.18, 0.35), Vector2(1.82, 2.65), Vector2(2.65, 1.18), Vector2(0.35, 1.82)]:
			add.call({"art": LAMP, "at": o + spot, "flip": false, "width": 0.11, "foot": 0.97})
	# railings: 14 pieces a side, two left out for the gate in the middle
	if _rail_tex.is_empty():
		return
	var tex: Texture2D = _rail_tex[0]
	var start: Vector2 = _rail_tex[1]
	var post: Texture2D = _rail_tex[2]
	var post_at: Vector2 = _rail_tex[3]
	var e := 0.07
	var l := CityPlaceholders.RAIL_LEN
	var rk: float = _rail_tex[4]
	var size := tex.get_size() / rk
	var tex_v: Texture2D = _rail_tex[5] if _rail_tex.size() > 5 else null
	for side in 4:
		for i in int(floor((3.0 - 0.2) / l + 0.01)):
			var t := 0.1 + i * l
			if absf(t + l * 0.5 - 1.5) < 0.15:
				continue
			var a: Vector2
			var along_v := side % 2 == 1
			match side:
				0: a = o + Vector2(t, e)                ## far edge, along u
				1: a = o + Vector2(e, t)                ## far edge, along v
				2: a = o + Vector2(t, 3.0 - e)          ## near edge, along u
				_: a = o + Vector2(3.0 - e, t)          ## near edge, along v
			var p := world(a.x, a.y)
			var r: Rect2
			var piece_tex := tex
			var flip := along_v
			if along_v and tex_v != null:
				piece_tex = tex_v
				flip = false
				r = Rect2(p - _rail_tex[6] / rk, tex_v.get_size() / rk)
			elif along_v:
				r = Rect2(p - Vector2(size.x - start.x / rk, start.y / rk), size)
			else:
				r = Rect2(p - start / rk, size)
			var mid := a + (Vector2(0, l * 0.5) if along_v else Vector2(l * 0.5, 0))
			_prop_list.append({"tex": piece_tex, "rect": r, "flip": flip, "at": mid, "block": block, "band": band,
					"park": true, "depth": mid.x + mid.y})
		# posts at the corners and either side of the gate
		for t in [0.1, 1.3, 1.7, 2.9]:
			var a: Vector2
			match side:
				0: a = o + Vector2(t, e)
				1: a = o + Vector2(e, t)
				2: a = o + Vector2(t, 3.0 - e)
				_: a = o + Vector2(3.0 - e, t)
			var ps := post.get_size() / _rail_post_k
			_prop_list.append({"tex": post, "rect": Rect2(world(a.x, a.y) - post_at / rk, ps), "flip": false, "at": a,
					"block": block, "band": band, "park": true, "depth": a.x + a.y + 0.001})


func _draw_prop(prop: Dictionary) -> void:
	if not prop.has("rect"):
		_place_prop(prop)
	if prop.has("shadow"):
		_c.draw_texture_rect(_glow, prop["shadow"], false, Color(0.05, 0.07, 0.03, 0.45 * mood.get("shadow", 1.0)))
	_blit(prop["tex"], prop["rect"], prop["flip"], _amb(prop.get("tint", Color.WHITE)))


## Where a prop's sprite goes, worked out the first time it is drawn: "tex",
## "rect", and for trees "tint" and "shadow". (Park railings come with theirs.)
func _place_prop(prop: Dictionary) -> void:
	var tex: Texture2D = _tex[prop["art"]]
	var w: float = UNIT_W * prop["width"]
	var h := tex.get_height() * w / tex.get_width()
	var p := world(prop["at"].x, prop["at"].y)
	prop["tex"] = tex
	## "foot": how far down the sprite its ground point sits (0.9 trees, 0.5 for a flat park lot)
	var foot: float = prop["foot"]
	if foot < 0.6:
		## A park lot: its painted ground diamond's bottom corner sits on the square's bottom corner.
		var bottom := world(prop["at"].x + w / UNIT_W * 0.5, prop["at"].y + w / UNIT_W * 0.5)
		prop["rect"] = Rect2(Vector2(p.x - w * 0.5, bottom.y - h), Vector2(w, h))
		return
	if prop.get("shade", false):
		## soft shadow of the crown, thrown down and right (light from the upper left)
		var sh := Vector2(w * 0.42, w * 0.2)
		var c := p + Vector2(w * 0.12, w * 0.02)
		prop["shadow"] = Rect2(c - sh, sh * 2.0)
		prop["tint"] = Color(0.95, 1.0, 0.9) if prop.get("lush", false) else TREE_TINT
	prop["rect"] = Rect2(Vector2(p.x - w * 0.5, p.y - h * foot), Vector2(w, h))


## Rival hoods walking their turf: two on every owned block, and a few strays.
## None on the player's: the gangsters there are real, each with his face over him.
func _spawn_walkers() -> void:
	if (_walk.get("dl", []).size() < 4 or _walk.get("ul", []).size() < 4) and _gang_looks.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	for block: Block in grid.blocks.values():
		var n := 2 if block.territory_owner_id() != "" else (1 if rng.randf() < 0.25 else 0)
		if block.territory_owner_id() == GameState.player_gang_id:
			n = 0
		for j in n:
			_walkers.append({"block": block, "p": rng.randf() * 4.0 * _ring_side(),
					"dir": 1.0 if rng.randf() < 0.5 else -1.0, "phase": rng.randf() * 4.0})


func _ring_side() -> float:
	return 3.0 + WALK


## A walker's position on the pavement ring round its block, and its heading.
func _walker_units(w: Dictionary) -> Vector2:
	return _walker_pose(w)[0]


func _walker_pose(w: Dictionary) -> Array:
	var block: Block = w["block"]
	var o := _origin(block) - Vector2(WALK * 0.5, WALK * 0.5)
	var side := _ring_side()
	var p: float = w["p"]
	var leg := int(p / side) % 4
	var f := p - leg * side
	var corners := [o, o + Vector2(side, 0), o + Vector2(side, side), o + Vector2(0, side)]
	var heads := [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]
	var head: Vector2 = heads[leg] * w["dir"]
	var at: Vector2 = corners[leg] + heads[leg] * f
	return [at, head]


func _draw_walker(w: Dictionary) -> void:
	var pose := _walker_pose(w)
	var at: Vector2 = pose[0]
	var head: Vector2 = pose[1]
	# Front frames walk towards +v (down-left), back frames towards -u (up-left);
	# mirrored they cover +u and -v.
	var towards_viewer := head.x > 0.0 or head.y > 0.0
	var frames: Array = _walk["dl" if towards_viewer else "ul"]
	var flip := head.x > 0.0 or head.y < 0.0
	var h := WALKER_HEIGHT
	var foot := 1.0
	if not _gang_looks.is_empty():
		var look: Dictionary = _gang_looks[int(w["phase"] * 10.0) % _gang_looks.size()]
		frames = look["walk_dl" if towards_viewer else "walk_ul"]
		h = CityCitizens.CELL_H
		foot = 0.97
	var frame: Texture2D = frames[int(_walk_clock * 8.0 + w["phase"]) % frames.size()]
	var wd := frame.get_width() * h / frame.get_height()
	var p := world(at.x, at.y)
	_blit(frame, Rect2(Vector2(p.x - wd * 0.5, p.y - h * foot), Vector2(wd, h)), flip, _amb(Color.WHITE))


# ---------------------------------------------------------------- traffic
#
# Cars drive a network of junctions: every junction is a node, every open stretch
# of street between two junctions an edge. A car runs down its edge in the
# right-hand lane, and at the junction picks its next edge (mostly straight on,
# sometimes left or right, a U-turn only at a dead end) and steers through on a
# curve, so its heading turns smoothly through the eight sprite directions.

## Junction (jx, jy) in lot units.
func _node_at(j: Vector2i) -> Vector2:
	return Vector2(line_mid(j.x), line_mid(j.y))


## The open streets leaving junction j, as unit steps in junction space.
func _exits(j: Vector2i) -> Array[Vector2i]:
	return _arm_set(j.x, j.y)


## How far a car stays clear of junction j's middle when it runs along d:
## half the width of the street it is crossing.
func _clear(j: Vector2i, d: Vector2i) -> float:
	return (line_width(j.x) if d.x != 0 else line_width(j.y)) * 0.5


## The right-hand lane's offset from the centre line for heading d, in lots.
func _lane(d: Vector2i, j: Vector2i) -> Vector2:
	var w := line_width(j.y) if d.x != 0 else line_width(j.x)
	# Avenues: beside the tram tracks. Side streets: in the middle of the half of
	# the roadway between the centre and the footpath, so cars stay off the kerb.
	var off := w * 0.23 if w > 1.5 else (w * 0.5 - FOOT_SIDE) * 0.5
	return Vector2(-d.y, d.x) * off


func _spawn_cars() -> void:
	if _car_tex.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1927
	var count := maxi(grid.width, grid.height)
	for jx in range(-OUT_RINGS, count + OUT_RINGS + 1):
		for jy in range(0, count + OUT_RINGS + 1):
			var j := Vector2i(jx, jy)
			for d: Vector2i in _exits(j):
				if d.x < 0 or d.y < 0:
					continue
				var along := is_avenue(jy) if d.x != 0 else is_avenue(jx)
				var busy := 0.5 if along else 0.2
				if not _in_city(j) or not _in_city(j + d):
					busy = 0.12               ## the outskirts: quieter streets, mostly in the dark
				for dir in [d, -d]:
					var from: Vector2i = j if dir == d else j + d
					if rng.randf() < busy:
						var car := {"from": from, "dir": dir, "s": rng.randf() * 2.0, "piece": 0, "id": _cars.size(),
								"kind": VEHICLE_KINDS[rng.randi() % VEHICLE_KINDS.size()],
								"cruise": CAR_SPEED * rng.randf_range(0.8, 1.15), "v": 0.0,
								"rng": rng.randi()}
						_route(car)
						car["pos"] = _car_point(car)
						var clash := false
						for other in _cars:
							if other.has("pos") and other["pos"].distance_to(car["pos"]) < GAP:
								clash = true          ## don't start on top of another car
								break
						if not clash:
							_cars.append(car)


## Traffic lights where an avenue crosses another street: the two directions
## take turns (amber, then a moment of red both ways), so cars bunch up at the
## line and go together. Avenues get the longer green.
const SIGNAL_GREEN_AVENUE := 9.0
const SIGNAL_GREEN_SIDE := 5.5
const SIGNAL_AMBER := 1.6
const SIGNAL_ALL_RED := 1.0
var _sig_clock := 0.0
var _signals := {}                  ## Vector2i junction -> phase offset, seconds
var _signals_for: CityGrid = null


func _signal_list() -> Dictionary:
	if _signals_for == grid:
		return _signals
	_signals_for = grid
	_signals.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1923
	var count := maxi(grid.width, grid.height)
	for jx in range(count + 1):
		for jy in range(count + 1):
			var j := Vector2i(jx, jy)
			var arms := _exits(j)
			var along_u := arms.has(Vector2i(1, 0)) or arms.has(Vector2i(-1, 0))
			var along_v := arms.has(Vector2i(0, 1)) or arms.has(Vector2i(0, -1))
			if arms.size() >= 3 and along_u and along_v and (is_avenue(jx) or is_avenue(jy)):
				_signals[j] = rng.randf() * 30.0
	return _signals


## The light facing traffic along axis (0: along u, 1: along v) at junction j:
## 0 green, 1 amber, 2 red; -1 where there is no light.
func _signal(j: Vector2i, axis: int) -> int:
	var lights := _signal_list()
	if not lights.has(j):
		return -1
	var gu := SIGNAL_GREEN_AVENUE if is_avenue(j.y) else SIGNAL_GREEN_SIDE   ## along u runs on v-line j.y
	var gv := SIGNAL_GREEN_AVENUE if is_avenue(j.x) else SIGNAL_GREEN_SIDE
	var half_u := gu + SIGNAL_AMBER + SIGNAL_ALL_RED
	var cycle := half_u + gv + SIGNAL_AMBER + SIGNAL_ALL_RED
	var t := fposmod(_sig_clock + lights[j], cycle)
	if axis == 1:
		t = fposmod(t - half_u, cycle)       ## v's turn starts where u's ends
		gu = gv
	if t < gu:
		return 0
	if t < gu + SIGNAL_AMBER:
		return 1
	return 2


## Lay out a car's current stretch: piece 0 runs straight down the street from
## just past one junction to just before the next, piece 1 curves through it onto
## the next street, chosen here.
func _route(car: Dictionary) -> void:
	var from: Vector2i = car["from"]
	var d: Vector2i = car["dir"]
	var to := from + d
	var a := _node_at(from)
	var b := _node_at(to)
	var dv := Vector2(d)
	var start := a + dv * _clear(from, d) + _lane(d, from)
	var stop := b - dv * (_clear(to, d) + STOP_BACK) + _lane(d, from)
	# next street: straight on most often, a turn sometimes, back only if stuck
	var exits := _exits(to)
	var options: Array[Vector2i] = []
	var weights: Array[float] = []
	for e: Vector2i in exits:
		if e == -d:
			continue
		options.append(e)
		weights.append(3.0 if e == d else 1.0)
	var nd := -d
	if not options.is_empty():
		var total := 0.0
		for w in weights:
			total += w
		var seed_rng := RandomNumberGenerator.new()
		seed_rng.seed = car["rng"]
		car["rng"] = seed_rng.randi()
		var pick := seed_rng.randf() * total
		for i in options.size():
			pick -= weights[i]
			if pick <= 0.0:
				nd = options[i]
				break
	var ndv := Vector2(nd)
	var exit_at := b + ndv * _clear(to, nd) + _lane(nd, to)
	# a cubic curve: leave the lane heading d, arrive heading nd
	var k := maxf(stop.distance_to(exit_at) * 0.5, 0.25)
	if nd == -d:
		k = maxf(k, 0.6)
	car["p0"] = start
	car["p1"] = stop
	car["c1"] = stop + dv * k
	car["c2"] = exit_at - ndv * k
	car["p2"] = exit_at
	car["next"] = nd
	car["len0"] = maxf(start.distance_to(stop), 0.001)
	var l := 0.0
	var prev := stop
	for i in range(1, 9):
		var q := _bez(car, i / 8.0)
		l += prev.distance_to(q)
		prev = q
	car["len1"] = maxf(l, 0.001)
	car["s"] = minf(car["s"], car["len0"])


## Is junction j on the map (not out in the outskirts)?
func _in_city(j: Vector2i) -> bool:
	var count := maxi(grid.width, grid.height)
	return j.x >= 0 and j.y >= 0 and j.x <= count and j.y <= count


## Is junction j on the outskirts' last line, out in the dark?
func _out_edge(j: Vector2i) -> bool:
	var count := maxi(grid.width, grid.height)
	return j.x <= -OUT_RINGS or j.x >= count + OUT_RINGS or j.y >= count + OUT_RINGS


## A car that drove off into the dark comes back on another street from the
## dark, heading in: the city's traffic seems to come from far beyond the map.
func _re_enter(car: Dictionary) -> void:
	var count := maxi(grid.width, grid.height)
	var rng := RandomNumberGenerator.new()
	rng.seed = car["rng"]
	car["rng"] = rng.randi()
	var side := rng.randi() % 3
	var k := rng.randi_range(0, count + OUT_RINGS - 1)
	match side:
		0:                                  ## from the -u side
			car["from"] = Vector2i(-OUT_RINGS, k)
			car["dir"] = Vector2i(1, 0)
		1:                                  ## from the +u side
			car["from"] = Vector2i(count + OUT_RINGS, k)
			car["dir"] = Vector2i(-1, 0)
		_:                                  ## from the +v side
			car["from"] = Vector2i(rng.randi_range(-OUT_RINGS + 1, count + OUT_RINGS - 1), count + OUT_RINGS)
			car["dir"] = Vector2i(0, -1)
	car["s"] = 0.0
	car["v"] = car["cruise"]
	car.erase("head")


func _bez(car: Dictionary, t: float) -> Vector2:
	var u := 1.0 - t
	return car["p1"] * u * u * u + car["c1"] * 3.0 * u * u * t + car["c2"] * 3.0 * u * t * t + car["p2"] * t * t * t


## Move every car: ease towards its cruising speed (slower through turns),
## hang back behind the car ahead in its lane, hand over to the next street.
func _drive(delta: float) -> void:
	_sig_clock += delta
	_build_obstacles()
	if citizens != null:
		citizens.add_obstacles(_near)    ## people on a crossing: cars wait for them
	var lanes := {}
	for car in _cars:
		if car.get("tram", false):
			if car.get("hold", 0.0) > 0.0:
				car["hold"] = car["hold"] - delta
				continue                  ## at a stop: people getting on
			if _tram_blocked(car):
				continue                  ## something on the track ahead: wait
			var t: float = car["t"] + car["dir"] * car["speed"] * delta
			if car["wrap"]:
				t = car["lo"] + fposmod(t - car["lo"], car["hi"] - car["lo"])
			elif t > car["hi"] or t < car["lo"]:
				car["dir"] = -car["dir"]
				t = clampf(t, car["lo"], car["hi"])
			car["t"] = t
			continue
		var key: Vector4i = Vector4i(car["from"].x, car["from"].y, car["dir"].x, car["dir"].y)
		if not lanes.has(key):
			lanes[key] = []
		lanes[key].append(car)
	# Junctions in use: a car only pulls into one when nothing crossing it is there.
	var busy := {}
	for car in _cars:
		if not car.get("tram", false) and car["piece"] == 1:
			var j: Vector2i = car["from"] + car["dir"]
			if not busy.has(j):
				busy[j] = []
			busy[j].append(car)
	for key in lanes:
		var lane: Array = lanes[key]
		lane.sort_custom(func(x, y): return _progress(x) > _progress(y))
		for i in lane.size():
			var car: Dictionary = lane[i]
			var target: float = car["cruise"]
			if car.get("hold", 0.0) > 0.0:
				car["hold"] = car["hold"] - delta
				target = 0.0              ## a cab pulled in for a fare
			if car["piece"] == 1 and car["next"] != car["dir"]:
				target *= TURN_SLOW
			elif car["piece"] == 0 and car["next"] != car["dir"] and car["len0"] - car["s"] < 0.5:
				target *= lerpf(TURN_SLOW, 1.0, (car["len0"] - car["s"]) / 0.5)
			if i > 0:
				var room := _progress(lane[i - 1]) - _progress(car) - GAP
				target = minf(target, maxf(room, 0.0) * 2.0)
			var left: float = car["len0"] - car["s"]
			var junction: Vector2i = car["from"] + car["dir"]
			var limit := INF                  ## the most it may move this frame
			# Traffic light: stop at the line on red, and on amber unless too close to stop.
			if car["piece"] == 0 and left > 0.02:
				var light := _signal(junction, 0 if car["dir"].x != 0 else 1)
				if light == 2 or (light == 1 and left > car["v"] * 0.8 + 0.15):
					var stop := maxf(left - 0.05, 0.0)
					target = minf(target, stop * 2.0)
					if left < 0.6:
						limit = minf(limit, stop)
			if car["piece"] == 0 and left < 0.4 and _blocked(car, busy.get(junction, [])):
				target = minf(target, maxf(left - 0.05, 0.0) * 3.0)   ## wait at the line
				limit = minf(limit, maxf(left - 0.05, 0.0))
			# anything at all in the way just ahead (a car merging into this
			# street, one still turning out of the junction, a tram): hang back
			var room := _room_ahead(car, delta)
			if room < INF:
				target = minf(target, maxf(room, 0.0) * 2.5)
				limit = minf(limit, maxf(room, 0.0))
			if i > 0:
				limit = minf(limit, maxf(_progress(lane[i - 1]) - _progress(car) - GAP, 0.0))
			car["v"] = lerpf(car["v"], target, 1.0 - exp(-3.0 * delta))
			if car["v"] * delta > limit:
				car["v"] = limit / delta      ## brake hard rather than run into it
			car["s"] += car["v"] * delta
			if car["piece"] == 0 and car["s"] >= car["len0"]:
				car["s"] -= car["len0"]
				car["piece"] = 1
				if not busy.has(junction):
					busy[junction] = []
				busy[junction].append(car)
			if car["piece"] == 1 and car["s"] >= car["len1"]:
				var spill: float = car["s"] - car["len1"]
				car["from"] = car["from"] + car["dir"]
				car["dir"] = car["next"]
				car["piece"] = 0
				car["s"] = spill
				if _out_edge(car["from"]):
					_re_enter(car)            ## gone into the dark: another car comes in somewhere else
				_route(car)
	for car in _cars:
		if not car.get("tram", false):
			var was: Vector2 = car.get("pos", Vector2.ZERO)
			car["pos"] = _car_point(car)
			var step: Vector2 = car["pos"] - was
			if step.length_squared() > 1e-8:
				car["head"] = step


## Every vehicle's position on a coarse grid (one lot per cell), so each car
## only checks the few vehicles near it. Trams count three times, along their length.
const LOOK := 0.85                 ## how far ahead a car watches for anything in its way, lots
const BODY := 0.46                 ## and stops this far short of it (centre to centre)
const SIDE := 0.22                 ## anything nearer than this to its path is in its way
var _near := {}                    ## Vector2i cell -> [[point, vehicle], ...]


func _build_obstacles() -> void:
	_near.clear()
	for v in _cars:
		var pts: Array[Vector2] = []
		if v.get("tram", false):
			var at := _car_units(v)
			var axis := Vector2(1, 0) if v["axis"] == 0 else Vector2(0, 1)
			pts = [at, at + axis * 0.35, at - axis * 0.35]
		else:
			var at: Vector2 = v.get("pos", _car_point(v))
			var hd := _heading(v) * 0.17      ## nose and tail as well as the middle
			pts = [at, at + hd, at - hd]
		for p in pts:
			var cell := Vector2i(floori(p.x), floori(p.y))
			if not _near.has(cell):
				_near[cell] = []
			_near[cell].append([p, v])


## The heading a car is pointing, in lots.
func _heading(car: Dictionary) -> Vector2:
	var h: Vector2 = car.get("head", Vector2(car["dir"]))
	return h.normalized() if h.length_squared() > 1e-8 else Vector2(car["dir"])


## Is q in the path just ahead of a vehicle at p heading h? Returns how far ahead, or -1.
static func _in_path(p: Vector2, h: Vector2, q: Vector2, look: float, side: float) -> float:
	var rel := q - p
	var ahead := rel.dot(h)
	if ahead <= 0.02 or ahead > look:
		return -1.0
	if absf(rel.x * h.y - rel.y * h.x) > side:
		return -1.0
	return ahead


## How far this car can go before it reaches something in its way (INF: clear).
## Two cars in each other's way: the one with the lower id goes first. A car
## that has been stuck for a while squeezes on, so traffic never locks solid.
func _room_ahead(car: Dictionary, delta: float) -> float:
	car.erase("yield_to")
	if car.get("ghost", 0.0) > 0.0:
		car["ghost"] = car["ghost"] - delta
		return INF
	var p: Vector2 = car.get("pos", _car_point(car))
	var h := _heading(car)
	var cell := Vector2i(floori(p.x), floori(p.y))
	var best := INF
	var blocker = null
	# only the cells its path ahead runs through, not all nine round it
	var x0 := maxi(cell.x - 1, floori(p.x + minf(h.x, 0.0) * LOOK - SIDE))
	var x1 := mini(cell.x + 1, floori(p.x + maxf(h.x, 0.0) * LOOK + SIDE))
	var y0 := maxi(cell.y - 1, floori(p.y + minf(h.y, 0.0) * LOOK - SIDE))
	var y1 := mini(cell.y + 1, floori(p.y + maxf(h.y, 0.0) * LOOK + SIDE))
	for cx in range(x0, x1 + 1):
		for cy in range(y0, y1 + 1):
			var here = _near.get(Vector2i(cx, cy))
			if here == null:
				continue
			for e in here:
				var other: Dictionary = e[1]
				if is_same(other, car):
					continue
				var ahead := _in_path(p, h, e[0], LOOK, SIDE)
				if ahead < 0.0:
					continue
				if other.get("ped", false):
					pass                  ## someone on a crossing: wait for them
				elif not other.get("tram", false):
					if car["piece"] == 1 and other["piece"] == 0 and other["from"] + other["dir"] == car["from"] + car["dir"] \
							and other["len0"] - other["s"] < 0.2:
						continue          ## a car waiting at this junction's line: its nose isn't in the way
					var op: Vector2 = other.get("pos", _car_point(other))
					if ahead > BODY + 0.1 and _in_path(op, _heading(other), p, LOOK, SIDE) >= 0.0 and car["id"] < other["id"]:
						continue          ## both in each other's way: the lower id goes
				else:
					car["yield_to"] = other
				if ahead - BODY < best:
					best = ahead - BODY
					blocker = other
	# Only a car held up by traffic crossing it can be in a deadlock; one
	# queueing behind a car going its way just waits its turn.
	var queueing: bool = blocker != null and not blocker.get("tram", false) and (blocker.get("ped", false) or _heading(blocker).dot(h) > 0.7)
	if best < 0.05 and car["v"] < 0.05 and not queueing:
		car["stuck"] = car.get("stuck", 0.0) + delta
		if car["stuck"] > 4.0:
			car["stuck"] = 0.0
			car["ghost"] = 1.2
	else:
		car["stuck"] = 0.0
	return best


## A tram stops for a car on its track just ahead, unless that car is itself
## waiting for this tram (the tram has right of way).
func _tram_blocked(tram: Dictionary) -> bool:
	var at := _car_units(tram)
	var axis := Vector2(1, 0) if tram["axis"] == 0 else Vector2(0, 1)
	var h := axis * float(tram["dir"])
	var cell := Vector2i(floori(at.x), floori(at.y))
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			for e in _near.get(cell + Vector2i(dx, dy), []):
				var other: Dictionary = e[1]
				if is_same(other, tram) or other.get("tram", false):
					continue
				if _in_path(at, h, e[0], 0.95, 0.2) >= 0.0 and not is_same(other.get("yield_to"), tram):
					return true
	return false


## Would this car cross the path of a car already in the junction? Two cars
## going straight on along the same street (either way) don't cross.
func _blocked(car: Dictionary, inside: Array) -> bool:
	var straight: bool = car["next"] == car["dir"]
	for other: Dictionary in inside:
		if is_same(other, car):
			continue
		var d: Vector2i = other["dir"]
		if straight and other["next"] == d and (d == car["dir"] or d == -car["dir"]):
			continue
		if d == car["dir"]:
			continue        ## same lane: the queue already keeps them apart
		return true
	return false


## Distance along the car's current street, for queueing.
func _progress(car: Dictionary) -> float:
	return car["s"] + (car["len0"] if car["piece"] == 1 else 0.0)


func _car_point(car: Dictionary) -> Vector2:
	if car["piece"] == 0:
		return car["p0"].lerp(car["p1"], clampf(car["s"] / car["len0"], 0.0, 1.0))
	return _bez(car, clampf(car["s"] / car["len1"], 0.0, 1.0))


## A tram each way on every avenue, sharing the open runs the cars use.
func _spawn_trams() -> void:
	if not _car_tex.has("tram/along-u"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1925
	var count := maxi(grid.width, grid.height)
	var n := _span()
	for axis in 2:
		for k in range(count + 1):
			if not is_avenue(k):
				continue
			var seg := 0
			while seg < count:
				if not street_open(axis, k, seg):
					seg += 1
					continue
				var first := seg
				while seg < count and street_open(axis, k, seg):
					seg += 1
				if seg - first < 3:
					continue
				var whole := first == 0 and seg == count
				var lo := 0.0 if whole else _street_mid(first)
				var hi := n if whole else _street_mid(seg)
				var wrap := whole
				if whole:
					# on out into the dark beyond the map; along v the line starts
					# at the waterfront, where the tram turns back (double-ended)
					hi = n + out_reach()
					if axis == 0:
						lo = -out_reach()
					else:
						lo = _street_mid(0) + 0.6
						wrap = false
				for dir in [-1, 1]:
					_cars.append({"axis": axis, "line": _street_mid(k), "width": _lw[k], "dir": dir, "tram": true,
							"t": lerpf(lo, hi, rng.randf()), "speed": 0.55, "kind": 0, "lo": lo, "hi": hi, "wrap": wrap})


func _car_depth(car: Dictionary) -> float:
	var at := _car_units(car)
	return at.x + at.y


## Where a car is, in units. Trams keep to their track either side of the middle.
func _car_units(car: Dictionary) -> Vector2:
	if not car.get("tram", false):
		return car["pos"] if car.has("pos") else _car_point(car)
	var side := 1.0 if car["axis"] == 0 else -1.0
	var lane: float = car["line"] + TRACK_OFFSET * car["dir"] * side
	if car["axis"] == 0:
		return Vector2(car["t"], lane)
	return Vector2(lane, car["t"])


## Which of the eight sprites faces the way a car moves on screen.
func _facing(screen_dir: Vector2) -> String:
	var best := "s"
	var best_dot := -2.0
	var refs := {"s": Vector2(0, 1), "n": Vector2(0, -1), "e": Vector2(1, 0), "w": Vector2(-1, 0),
			"se": Vector2(2, 1).normalized(), "sw": Vector2(-2, 1).normalized(),
			"ne": Vector2(2, -1).normalized(), "nw": Vector2(-2, -1).normalized()}
	for k: String in refs:
		var d: float = screen_dir.dot(refs[k])
		if d > best_dot:
			best_dot = d
			best = k
	return best


func _draw_car(car: Dictionary) -> void:
	var at := _car_units(car)
	var light := edge_light(at)
	if light < 0.02:
		return                            ## out in the dark
	var p := world(at.x, at.y)
	var tex: Texture2D
	var w: float
	var heading := Vector2(0, 1)
	if car.get("tram", false):
		tex = _car_tex.get("tram/along-u" if car["axis"] == 0 else "tram/along-v")
		if tex == null:
			return
		w = UNIT_W * TRAM_WIDTH
		heading = world(1, 0) if car["axis"] == 0 else world(0, 1)
		heading *= car["dir"]
	else:
		var hd: Vector2 = car.get("head", Vector2(car["dir"]))
		heading = world(hd.x, hd.y).normalized()
		var kind: String = car["kind"]
		tex = _car_tex.get(kind + "/" + _facing(heading))
		var ref: Texture2D = _car_tex.get(kind + "/sw")
		if tex == null or ref == null:
			return
		w = UNIT_W * CAR_WIDTH * tex.get_width() / ref.get_width()   ## same scale in every view
	var h := tex.get_height() * w / tex.get_width()
	var r := Rect2(Vector2(p.x - w * 0.5, p.y - h * 0.62), Vector2(w, h))
	var lights: float = mood["lights"]
	if lights > 0.05 and heading.y > 0.0:
		var ahead := p + heading * UNIT_W * 0.3
		var g := Vector2(UNIT_W * 0.28, UNIT_H * 0.28)
		_c.draw_texture_rect(_glow, Rect2(ahead - g, g * 2.0), false, Color(1, 0.9, 0.6, 0.5 * lights * light))
	_blit(tex, r, false, _amb(shade(light)))


func _draw_building(block: Block, i: int, clip := Vector2(-INF, INF), drawer: Block = null) -> void:
	var b: Business = block.businesses[i]
	var lot := _lot_units(block, i)
	var look := stage.look_of(b)
	if is_down(block, i):
		if block.is_big():
			## a big building comes down as a block of rubble (each half by its own block)
			var o := _origin(drawer if drawer != null else block)
			for y in 3:
				for x in 3:
					_draw_rubble(o + Vector2(x, y))
		else:
			_draw_rubble(lot)
		return
	var art := _art_at(block, i)
	if not _tex.has(art):
		_c.draw_colored_polygon(_diamond(lot.x + 0.1, lot.y + 0.1, 0.8, 0.8), _amb(Color(0.5, 0.4, 0.35)))
		return
	var r := _lot_rect(block, i, art)
	var flip := _flipped(block, i) and not block.is_big()
	if clip != Vector2(-INF, INF):
		_draw_big_part(block, i, art, r, clip)
		return

	var outline := Color(0, 0, 0, 0)
	var tint := Color.WHITE
	var here := block.block_id
	var valid: bool = valid_slots.get(here, []).has(i)
	if target_mode:
		if not valid:
			tint = Color(0.35, 0.35, 0.42)
		if here == hot_block_id and i == hot_slot:
			outline = Color(1, 1, 0.3) if valid else Color(1, 0.3, 0.3)
		elif valid:
			outline = Color(1, 1, 1, 0.55)
	elif here == hot_block_id and i == hot_slot:
		outline = Color.WHITE
	elif here == focus_block_id and focus_slot < 0:
		outline = Color(1, 1, 0.3, 0.85)       ## whole block picked from a list
	if here == focus_block_id and i == focus_slot:
		outline = Color(1, 1, 0.3)
	if inspect_block == block and i == inspect_slot and not target_mode:
		outline = Color(0.95, 0.75, 0.35)
	if outline.a > 0.0:
		var o := 2.5 / zoom
		for off in [Vector2(-o, 0), Vector2(o, 0), Vector2(0, -o), Vector2(0, o), Vector2(-o, -o), Vector2(o, o), Vector2(-o, o), Vector2(o, -o)]:
			_blit(_sil[art], Rect2(r.position + off, r.size), flip, _unlit(outline))
	var wreck := _wreck_tex(look, art)
	if outline.a <= 0.0 and _trimmed(block, i):
		var edge := gang_color(b.owner_gang_id)
		if target_mode and not valid:
			edge = edge.darkened(0.5)
		var t := clampf(TRIM / zoom, 2.0, 8.0)
		for off in [Vector2(0, -t), Vector2(-t * 0.6, -t * 0.7), Vector2(t * 0.6, -t * 0.7)]:
			_blit(_sil[art], Rect2(r.position + off, r.size), flip, _unlit(edge))
	_blit(wreck if look == "burnt" else _tex[art], r, flip, tint * _amb(Color.WHITE))
	if look == "broken" and wreck != null and not block.is_big():
		_blit(wreck, r, flip, tint * _amb(Color.WHITE))
	if _sil.has(art) and not block.is_big() and look != "burnt":
		var cell: Vector2i = RING[i]
		_alley_wall(_sil[art], r, flip, cell.y < 2, cell.x < 2)
	if mood["lights"] > 0.01 and _lights.has(art) and _lit(block, i) and look == "":
		_blit(_lights[art], r, flip, Color(5, 1, 1, 1))   ## lit windows: _band_mat fades them with the mood
	orders.draw_roof(block, i, art, r)


## Whether a lot carries the roof trim instead of a button. The big landmarks,
## drawn in slices, keep the button.
func _trimmed(block: Block, i: int) -> bool:
	return paying_trim and block.businesses[i].status == Business.Status.PAYING and not block.is_big() \
			and i < RING.size() and _sil.has(_art_at(block, i))


## One vertical slice (screen x in clip) of the double block's building, with
## the same hover / target outline and night windows as a whole building.
func _draw_big_part(block: Block, i: int, art: String, r: Rect2, clip: Vector2) -> void:
	var here := block.block_id
	var outline := Color(0, 0, 0, 0)
	var tint := Color.WHITE
	var valid: bool = valid_slots.get(here, []).has(i)
	if target_mode:
		if not valid:
			tint = Color(0.35, 0.35, 0.42)
		if here == hot_block_id and i == hot_slot:
			outline = Color(1, 1, 0.3) if valid else Color(1, 0.3, 0.3)
		elif valid:
			outline = Color(1, 1, 1, 0.55)
	elif here == hot_block_id and i == hot_slot:
		outline = Color.WHITE
	elif here == focus_block_id:
		outline = Color(1, 1, 0.3, 0.85)
	if inspect_block == block and i == inspect_slot and not target_mode:
		outline = Color(0.95, 0.75, 0.35)
	if outline.a > 0.0 and _sil.has(art):
		var o := 2.5 / zoom
		for off in [Vector2(-o, 0), Vector2(o, 0), Vector2(0, -o), Vector2(0, o)]:
			_blit_part(_sil[art], Rect2(r.position + off, r.size), clip, _unlit(outline))
	_blit_part(_tex[art], r, clip, tint * _amb(Color.WHITE))
	if mood["lights"] > 0.01 and _lights.has(art):
		_blit_part(_lights[art], r, clip, Color(5, 1, 1, 1))


## The part of an atlas sprite drawn at r that lies between screen x clip.x and clip.y.
func _blit_part(tex: Texture2D, r: Rect2, clip: Vector2, modulate_color: Color) -> void:
	var f0 := clampf((clip.x - r.position.x) / r.size.x, 0.0, 1.0)
	var f1 := clampf((clip.y - r.position.x) / r.size.x, 0.0, 1.0)
	if f1 <= f0:
		return
	var dst := Rect2(r.position.x + f0 * r.size.x, r.position.y, (f1 - f0) * r.size.x, r.size.y)
	if tex is AtlasTexture:
		var reg: Rect2 = (tex as AtlasTexture).region
		var src := Rect2(reg.position.x + f0 * reg.size.x, reg.position.y, (f1 - f0) * reg.size.x, reg.size.y)
		_c.draw_texture_rect_region((tex as AtlasTexture).atlas, dst, src, modulate_color)
	else:
		var sz := tex.get_size()
		_c.draw_texture_rect_region(tex, dst, Rect2(f0 * sz.x, 0, (f1 - f0) * sz.x, sz.y), modulate_color)


## Shade the lower walls that face into the block (onto the yard or a narrow
## alley between neighbours), darkest at the foot of the wall and fading upward.
## The building's own silhouette masks it, so it never spills off the walls.
## left: the down-left face (looks along +v); right: the down-right face (+u).
func _alley_wall(sil: Texture2D, r: Rect2, flip: bool, left: bool, right: bool) -> void:
	if not (left or right) or not (sil is AtlasTexture):
		return
	var atlas: Texture2D = (sil as AtlasTexture).atlas
	var reg: Rect2 = (sil as AtlasTexture).region
	var rise := minf(r.size.y * 0.6, r.size.x * 0.8)
	# A few horizontal slices of the silhouette, darker towards the foot: plain
	# rects, so they batch with the buildings (a gradient polygon would not).
	var x0 := 0.0 if left else 0.5
	var x1 := 1.0 if right else 0.5
	for k in ALLEY_STEPS:
		var t0 := float(k) / ALLEY_STEPS           ## 0 at the foot
		var t1 := float(k + 1) / ALLEY_STEPS
		var f0 := Vector2(x0, 1.0 - t1 * rise / r.size.y)
		var f1 := Vector2(x1, 1.0 - t0 * rise / r.size.y)
		var dst := Rect2(r.position + f0 * r.size, (f1 - f0) * r.size)
		var src := Rect2(reg.position + f0 * reg.size, (f1 - f0) * reg.size)
		if flip:
			src.position.x = reg.position.x + (1.0 - f0.x) * reg.size.x
			src.size.x = -src.size.x
		_c.draw_texture_rect_region(atlas, dst, src, Color(0, 0, 0, ALLEY_WALL * (1.0 - (k + 0.5) / ALLEY_STEPS)))


## A colour that _band_mat draws as it is, without the mood's light.
func _unlit(c: Color) -> Color:
	return Color(c.r + 2.0, c.g, c.b, c.a) if _in_band else c


## Some buildings stay dark at night, so the lit city doesn't look uniform.
func _lit(block: Block, slot: int) -> bool:
	return ((block.grid_x * 11 + block.grid_y * 5 + slot * 3) % 5) != 0


## Colour c as seen in the current mood's light.
func _amb(c: Color) -> Color:
	if _in_band:
		return c                       ## _band_mat applies the light
	var a: Color = mood["ambient"]
	return Color(c.r * a.r, c.g * a.g, c.b * a.b, c.a)


## Each building casts a soft shadow away from the light (upper left of the
## screen), so down the +u street axis. Longer at dusk, none at night.
func _draw_shadows() -> void:
	var alpha := 0.3                       ## the layer's modulate scales this to the mood's darkness
	var reach := snappedf(mood["shadow_len"], 0.1)
	var inset := (1.0 - BUILDING_SCALE) * 0.5
	for block: Block in grid.blocks.values():
		for i in range(mini(RING.size(), block.businesses.size())):
			if is_down(block, i):
				continue
			var art := _art_at(block, i)
			if not _tex.has(art):
				continue
			var tall: float = _tex[art].get_height() / float(_tex[art].get_width())
			var lot := _lot_units(block, i)
			var fp := _lot_size(block, i)
			var l := reach * tall * (fp.x + fp.y) * 0.5
			if block.is_big():
				l *= 0.6                  ## most of a big sprite's height is its roofs and churchyard, not wall
			var wu := fp.x - inset * 2.0
			var wv := fp.y - inset * 2.0
			# one quad, fading towards its far end (cheaper than two stacked ones)
			var near := Color(0, 0, 0.04, alpha * 0.95)
			var far := Color(0, 0, 0.04, alpha * 0.4)
			_quad_add("shadow", null, _diamond(lot.x + inset, lot.y + inset, wu + l * 1.1, wv + 0.03),
					PackedColorArray([near, far, far, near]), PackedVector2Array())
	for lot: Array in outskirts.lots():
		var tex: Texture2D = _tex[lot[1]]
		var l := reach * tex.get_height() / float(tex.get_width())
		var near := Color(0, 0, 0.04, alpha * 0.95)
		var far := Color(0, 0, 0.04, alpha * 0.4)
		var at: Vector2 = lot[0]
		_quad_add("shadow", null, _diamond(at.x + inset, at.y + inset, 1.0 - inset * 2.0 + l * 1.1, 1.0 - inset * 2.0 + 0.03),
				PackedColorArray([near, far, far, near]), PackedVector2Array())
	_batch_flush()


## Warm pools of street-lamp light at the corners of every block.
func _draw_lamps() -> void:
	var col := Color(1.0, 0.8, 0.5, 0.34)   ## the layer's modulate fades it with the mood
	var r := Vector2(UNIT_W * 0.75, UNIT_H * 0.75)
	for block: Block in grid.blocks.values():
		var o := _origin(block)
		for c in [Vector2(-WALK * 0.5, -WALK * 0.5), Vector2(3.0 + WALK * 0.5, 3.0 + WALK * 0.5)]:
			var p := world(o.x + c.x, o.y + c.y)
			_c.draw_texture_rect(_glow, Rect2(p - r, r * 2.0), false, col)
	for o: Vector2 in outskirts.corners():       ## the outskirts' lamps (the dark over them dims these)
		for c in [Vector2(-WALK * 0.5, -WALK * 0.5), Vector2(3.0 + WALK * 0.5, 3.0 + WALK * 0.5)]:
			var p := world(o.x + c.x, o.y + c.y)
			_c.draw_texture_rect(_glow, Rect2(p - r, r * 2.0), false, col)


func _update_weather() -> void:
	if _weather == null:
		return
	# Only over the part of the map the HUD leaves visible: the shader runs for
	# every pixel it covers, so there is no point running it under the panels.
	var free := Rect2(0, hud_top, maxf(1.0, size.x - hud_right), maxf(1.0, size.y - hud_top - hud_bottom))
	_weather.position = free.position
	_weather.size = free.size
	var m := _weather.material as ShaderMaterial
	m.set_shader_parameter("origin", free.position)
	m.set_shader_parameter("view_size", free.size)
	m.set_shader_parameter("pan", pan)
	m.set_shader_parameter("zoom", zoom)
	m.set_shader_parameter("city_span", _span() if planner_page and grid != null else 0.0)
	for key in ["clouds", "cloud_dark", "fog", "rain", "storm", "vignette"]:
		m.set_shader_parameter(key, mood[key])
	m.set_shader_parameter("fog_color", mood["fog_color"])


func _blit(tex: Texture2D, r: Rect2, flip: bool, modulate_color: Color) -> void:
	if tex is AtlasTexture:
		# Drawn straight from the atlas page; a mirrored sprite just reads its
		# region backwards, so no draw transform breaks the GPU's batch.
		var src: Rect2 = tex.region
		if flip:
			src.size.x = -src.size.x       ## Godot reads a negative-width region mirrored, from the same start
		_c.draw_texture_rect_region(tex.atlas, r, src, modulate_color)
		return
	if not flip:
		_c.draw_texture_rect(tex, r, false, modulate_color)
		return
	# Mirror about the sprite's own centre line. (A negative-width rect does not
	# mirror in place: Godot draws it one sprite-width off to the side.)
	var base := Transform2D.IDENTITY     ## world layers are moved by the camera, not by a draw transform
	var mirror := Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(2.0 * r.get_center().x, 0))
	_c.draw_set_transform_matrix(base * mirror)
	_c.draw_texture_rect(tex, r, false, modulate_color)
	_c.draw_set_transform_matrix(base)


## Nothing left standing on a lot: rubble, not a burnt-out shell.
func is_down(block: Block, slot: int) -> bool:
	var look := stage.look_of(block.businesses[slot])
	return look == "rubble" or (look == "burnt" and (block.is_big() or _wreck_tex("burnt", _art_at(block, slot)) == null))


## A building's wrecked art, made by assets/art/tools/make_wrecks.py: "burnt"
## stands in for its sprite, "broken" goes over it. Loaded when first needed.
var _wrecks := {}


func _wreck_tex(look: String, art: String) -> Texture2D:
	if look != "burnt" and look != "broken":
		return null
	var path := "%s%s/%s/%s.png" % [ART, art.get_base_dir(), look, art.get_file()]
	if not _wrecks.has(path):
		_wrecks[path] = _mip(path) if ResourceLoader.exists(path) else null
	return _wrecks[path]


func _draw_rubble(lot: Vector2) -> void:
	if not _rubble_art.is_empty():
		var art := _rubble_art[int(lot.x * 7.0 + lot.y * 13.0) % _rubble_art.size()]
		_blit(_tex[art], _sprite_rect(art, lot), int(lot.x + lot.y) % 2 == 1, _amb(Color.WHITE))
		var glow_at := world(lot.x + 0.5, lot.y + 0.5)
		_c.draw_circle(glow_at + Vector2(4, -10), 7.0, _unlit(Color(0.9, 0.35, 0.1, 0.35)))
		return
	_c.draw_colored_polygon(_diamond(lot.x + 0.08, lot.y + 0.08, 0.84, 0.84), _amb(Color(0.16, 0.13, 0.12)))
	var c := world(lot.x + 0.5, lot.y + 0.5)
	for k in 6:
		var off := Vector2(((k * 37) % 50) - 25, ((k * 23) % 24) - 12)
		_c.draw_rect(Rect2(c + off, Vector2(10 + (k % 3) * 4, 5)), _amb(Color(0.33, 0.24, 0.20)))
	_c.draw_circle(c + Vector2(4, -6), 7.0, _unlit(Color(0.9, 0.35, 0.1, 0.55)))


## The border lines again, thin, over the buildings so they are never hidden.
func _draw_territory_edges() -> void:
	_turf.draw(_c, self)


## A status pin from the Gemini map-pin set (ui/icons/pin-*.png), its tip on
## the building's top: the white centre carries the owner's colour. False if
## the pin art is missing (the code-drawn pins are used instead).
func _draw_pin(b: Business, tip: Vector2, r_px: float, queued: bool, trimmed := false) -> bool:
	var name := ""
	match b.status:
		Business.Status.PAYING: name = "" if trimmed else "pin-gang"
		Business.Status.FRONT: name = "pin-front"
		Business.Status.RESISTING: name = "pin-warning"
		Business.Status.DESTROYED: name = "pin-destroyed"
	if name == "" and not queued:
		return true
	var size := r_px * 5.0
	if name != "":
		var tex := HudBrass.icon_tex(name)
		if tex == null:
			return false
		## A racket's diamond is bolder than a plain front's, and a shop that only
		## pays has a slightly smaller button.
		if RacketBeams.shows(b):
			size *= RACKET_PIN
		elif name == "pin-gang":
			size *= PAYING_PIN
		var r := Rect2(tip - Vector2(size * 0.5, size * 0.95), Vector2(size, size))
		_c.draw_texture_rect(tex, r, false)
		if name == "pin-gang":
			_c.draw_circle(r.position + Vector2(0.485, 0.355) * size, size * 0.2, gang_color(b.owner_gang_id))
		elif name == "pin-front":
			var c := r.position + Vector2(0.495, 0.39) * size
			var d := size * 0.2
			_c.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]),
					gang_color(b.owner_gang_id))
	size = r_px * 5.0
	if queued:
		var order := HudBrass.icon_tex("pin-order")
		if order == null:
			return false
		var q := size * 0.6
		_c.draw_texture_rect(order, Rect2(tip + Vector2(size * 0.3, -size * 0.9), Vector2(q, q)), false)
	return true


## Status pins above each building, drawn at a fixed screen size.
func _draw_markers() -> void:
	var r_px := clampf(5.0 * zoom / 0.5, 3.0, 7.0)
	## the screen, plus room for a block's far lots, its tallest roofs and the pins themselves
	var near := Rect2(to_world(Vector2.ZERO), size / zoom).grow(PICK_RISE + UNIT_W * 3.0 + 60.0 / zoom)
	for block: Block in grid.blocks.values():
		var marks: Array = marked_slots.get(block.block_id, [])
		# Most lots carry no pin, and working out where one would stand is the
		# slow part, so those (and blocks off the screen) are passed over first.
		if not near.has_point(world(_origin(block).x + 1.5, _origin(block).y + 1.5)):
			continue
		for i in range(mini(RING.size(), block.businesses.size())):
			var b: Business = block.businesses[i]
			if (b.status == Business.Status.NEUTRAL and not marks.has(i)) or stage.held.has(b.business_id):
				continue
			if _trimmed(block, i) and not marks.has(i):
				continue
			var anchor := lot_top(block, i)
			var s := to_screen(anchor) + Vector2(0, -r_px - 2)
			if _draw_pin(b, to_screen(anchor), r_px, marks.has(i), _trimmed(block, i)):
				continue
			match b.status:
				Business.Status.PAYING:
					_c.draw_circle(s, r_px + 1.5, Color(0, 0, 0, 0.75))
					_c.draw_circle(s, r_px, gang_color(b.owner_gang_id))
				Business.Status.FRONT:
					var d := r_px + 3.0
					var dia := PackedVector2Array([s + Vector2(0, -d), s + Vector2(d, 0), s + Vector2(0, d), s + Vector2(-d, 0)])
					_c.draw_colored_polygon(dia, Color.WHITE)
					dia = PackedVector2Array([s + Vector2(0, -d + 2), s + Vector2(d - 2, 0), s + Vector2(0, d - 2), s + Vector2(-d + 2, 0)])
					_c.draw_colored_polygon(dia, gang_color(b.owner_gang_id))
				Business.Status.RESISTING:
					_c.draw_circle(s, r_px + 1.5, Color(0, 0, 0, 0.75))
					_c.draw_circle(s, r_px, Color(1.0, 0.55, 0.1))
					_c.draw_string(_font, s + Vector2(-r_px * 0.3, r_px * 0.6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r_px * 1.7), Color.BLACK)
				Business.Status.DESTROYED:
					var x := r_px * 0.8
					_c.draw_line(s + Vector2(-x, -x), s + Vector2(x, x), Color(0.9, 0.15, 0.15), 3.0)
					_c.draw_line(s + Vector2(-x, x), s + Vector2(x, -x), Color(0.9, 0.15, 0.15), 3.0)
			if marks.has(i):
				var m := s + Vector2(r_px + 6, -r_px)
				_c.draw_circle(m, 5.0, Color(0, 0, 0, 0.8))
				_c.draw_circle(m, 3.5, Color(1.0, 0.9, 0.2))
