extends RefCounted
class_name InfluenceDefs
## How big a name you are, from CrewSystem.influence(): what you hold, plus
## fear and popularity. First-guess thresholds: tune after playtesting.

const TIERS := [
	{"name": "Corner", "at": 0, "note": "A few shops know your name."},
	{"name": "Street", "at": 10, "note": "Better men start asking for work."},
	{"name": "Ward", "at": 25, "note": "Shopkeepers nod before you do."},
	{"name": "District", "at": 50, "note": "Nobody opens up without a word to you."},
	{"name": "City", "at": 100, "note": "The whole town picks up when you ring."},
]


static func tier_of(influence: int) -> int:
	var t := 0
	for i in TIERS.size():
		if influence >= TIERS[i]["at"]:
			t = i
	return t


## 0-1: how far through its tier this influence is (1 at the top).
static func progress(influence: int) -> float:
	var t := tier_of(influence)
	if t == TIERS.size() - 1:
		return 1.0
	var from: float = TIERS[t]["at"]
	return (influence - from) / (TIERS[t + 1]["at"] - from)
