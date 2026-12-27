extends RefCounted
class_name Portraits
## Head-and-shoulders pictures of people for the lens cards.
##
## A painted portrait at assets/art/portraits/<person_id>.png always wins.
## Until those exist (see assets/art/PLACEHOLDERS.md) the picture is cut from
## the same Gemini walk sheet the person wears on the street: the front-facing
## idle frame, cropped to head and shoulders. So every card shows real art,
## never a code-drawn silhouette.

const PAINTED := "res://assets/art/portraits/%d.png"
## Painted studio portraits by kind and skin tone, <kind>-<n>-<skin>.png
## (gangster, businessman, workman, woman, woman-evening, older-woman, older-man,
## young-man, police, priest, newsboy): a person of
## that kind and skin gets one, picked by id. Only the skin tone that matches.
const KINDS := "res://assets/art/portraits/kinds/"
const BOSS := KINDS + "gangster-3-light.png"      ## the player's face: nobody else gets it
const CITIZENS := "res://assets/art/sprites/citizens/"
const GANGSTERS := "res://assets/art/sprites/gangsters/"
const CELL_W := 112          ## walk sheet cells are 112 x 128 (slice_walk_sheet.py)
const CELL_H := 128
const IDLE_FRONT := 2        ## idle row: down-left, up-left, down (front), left

static var _crops := {}      ## sheet path -> Texture2D (head and shoulders)
static var _sheets := {}     ## folder -> {kind -> {skin -> [paths]}}


## The picture for a person. gangster: dress them as one of the outfit.
static func of(p: Person, gangster := false) -> Texture2D:
	if p == null:
		return null
	var painted := PAINTED % p.id
	if ResourceLoader.exists(painted):
		return load(painted)
	var by_kind := kind_portrait(p, gangster)
	if by_kind != "":
		return load(by_kind)
	var path := sheet_for(p, gangster)
	return crop(path) if path != "" else null


## A face for someone who isn't a citizen: the desk sergeant, the editor.
static func stock(kind: String) -> Texture2D:
	var skins: Dictionary = _index(KINDS).get(kind, {})
	return load(skins.values()[0][0]) if not skins.is_empty() else null


## True when the person has a painted portrait (not a crop of a walk sheet).
static func is_painted(p: Person, gangster := false) -> bool:
	return p != null and (ResourceLoader.exists(PAINTED % p.id) or kind_portrait(p, gangster) != "")


## The painted portrait for this person's kind and skin, or "".
## Tries the most specific kind first (police, priest, older-man, young-man,
## woman-evening), then the general one, each only in a matching skin tone.
static func kind_portrait(p: Person, gangster := false) -> String:
	var kinds := _index(KINDS)
	if kinds.is_empty():
		return ""
	for kind in _kinds_for(p, gangster):
		if not kinds.has(kind):
			continue
		for skin in _skins_for(p):
			var pool: Array = kinds[kind].get(skin, []).filter(func(path): return path != BOSS)
			if not pool.is_empty():
				return pool[p.id % pool.size()]
	return ""


## The gangster pictures are all men, so a woman in the outfit keeps the face
## she had as a citizen.
static func _keeps_her_own(p: Person) -> bool:
	return p.gender == "F"


static func _kinds_for(p: Person, gangster: bool) -> Array:
	if gangster and not _keeps_her_own(p):
		return ["gangster"]
	if p.age < 16:
		return ["newsboy"]
	if p.gender == "F":
		if p.age >= 55:
			return ["older-woman", "woman"]
		return ["woman-evening", "woman"] if p.age < 30 and p.id % 3 == 0 else ["woman"]
	var job := p.occupation.to_lower()
	var out: Array = []
	if "police" in job or "patrolman" in job:
		out.append("police")
	if "priest" in job or "curate" in job:
		out.append("priest")
	if p.age >= 55:
		out.append("older-man")
	elif p.age < 25:
		out.append("young-man")
	out.append("workman" if _manual(p) else "businessman")
	return out


## Skin tones to try, best match first (brown falls back to dark, Chinese to
## asian then olive).
static func _skins_for(p: Person) -> Array:
	var skin := _skin_of(p)
	match skin:
		"brown":
			return ["brown", "dark"]
		"dark":
			return ["dark", "brown"]
	if p.ethnicity == "chinese":
		return ["asian", "olive"]
	return [skin]


## Which walk sheet a person wears (same rules as CityCitizens._look_for).
static func sheet_for(p: Person, gangster := false) -> String:
	gangster = gangster and not _keeps_her_own(p)
	var folder := GANGSTERS if gangster else CITIZENS
	var kinds := _index(folder)
	if kinds.is_empty():
		return ""
	var kind := ""
	if gangster:
		var names: Array = kinds.keys()
		names.sort()
		kind = names[p.id % names.size()]
	else:
		kind = "businessman"
		if p.age < 16:
			kind = "newsboy"
		elif p.gender == "F":
			kind = "older-woman" if p.age >= 55 else ("woman-evening" if p.age < 30 and p.id % 3 == 0 else "woman-day")
		elif "police" in p.occupation.to_lower():
			kind = "police"
		elif _manual(p):
			kind = "workman"
		if not kinds.has(kind):
			kind = kinds.keys()[0]
	var tones: Dictionary = kinds[kind]
	var pool: Array = tones.get(_skin_of(p), tones.get("any", tones.values()[0]))
	return pool[p.id % pool.size()]


static func _index(folder: String) -> Dictionary:
	if _sheets.has(folder):
		return _sheets[folder]
	var kinds := {}
	var dir := DirAccess.open(folder)
	if dir != null:
		var files: Array = []
		for f in dir.get_files():
			## exported builds list foo.png.import / .remap instead of foo.png
			var name := f.trim_suffix(".import").trim_suffix(".remap")
			if name.ends_with(".png") and not files.has(name):
				files.append(name)
		files.sort()
		for f in files:
			var parts: PackedStringArray = f.get_basename().rsplit("-", true, 2)
			var kind: String = parts[0] if parts.size() == 3 else f.get_basename()
			var skin: String = parts[2] if parts.size() == 3 else "any"
			if not kinds.has(kind):
				kinds[kind] = {}
			if not kinds[kind].has(skin):
				kinds[kind][skin] = []
			kinds[kind][skin].append(folder + f)
	_sheets[folder] = kinds
	return kinds


static func _manual(p: Person) -> bool:
	var job := p.occupation.to_lower()
	for w in ["labour", "docker", "porter", "driver", "mechanic", "hand", "worker", "cook", "butcher", "baker",
			"carter", "builder", "carpenter", "mason", "plumber", "steel", "yard", "out of work", "delivery", "janitor"]:
		if w in job:
			return true
	return p.id % 4 == 0 and not p.is_business_owner


static func _skin_of(p: Person) -> String:
	if "black" in p.ethnicity:
		return ["brown", "dark"][p.id % 2]
	match p.ethnicity:
		"chinese":
			return "olive"
		"italian", "russian", "jewish":
			return ["light", "olive"][p.id % 2]
	return "light"


## Head and shoulders from a walk sheet's front idle frame, scaled up 3x.
static func crop(path: String) -> Texture2D:
	if _crops.has(path):
		return _crops[path]
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	var out: Texture2D = null
	if tex != null:
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		var ch := img.get_height() / 3
		var cw := ch * CELL_W / CELL_H
		var cell := img.get_region(Rect2i(IDLE_FRONT * cw, ch * 2, cw, ch))
		var used := cell.get_used_rect()
		if used.has_area():
			## The figure is ~7 heads tall: keep the top ~40% (hat to chest),
			## a box a little wider than tall, centred on the hat.
			var h := int(used.size.y * 0.4)
			var w := int(h * 0.92)
			var cx := _top_centre(cell, used)
			var x := clampi(cx - w / 2, 0, maxi(0, cw - w))
			var y := maxi(0, used.position.y - 2)
			var head := cell.get_region(Rect2i(x, y, mini(w, cw - x), mini(h, ch - y)))
			head.convert(Image.FORMAT_RGBA8)
			head.resize(head.get_width() * 3, head.get_height() * 3, Image.INTERPOLATE_LANCZOS)
			out = ImageTexture.create_from_image(head)
	_crops[path] = out
	return out


## x of the middle of the opaque pixels in the top rows (the hat), so the
## crop centres on the head even when a gun sticks out to one side.
static func _top_centre(cell: Image, used: Rect2i) -> int:
	var lo := used.end.x
	var hi := used.position.x
	for yy in range(used.position.y, mini(used.end.y, used.position.y + int(used.size.y * 0.12))):
		for xx in range(used.position.x, used.end.x):
			if cell.get_pixel(xx, yy).a > 0.5:
				lo = mini(lo, xx)
				hi = maxi(hi, xx)
	return (lo + hi) / 2 if hi >= lo else used.get_center().x
