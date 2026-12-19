extends RefCounted
## Crises: the rule-bending boss round that ends every ante.

const FlagData := preload("res://scripts/data/flag_data.gd")

const LIST := [
	{"id": "embargo", "name": "Embargo", "desc": "All {cont} flags are debuffed"},
	{"id": "color_ban", "name": "Colour Ban", "desc": "Flags containing {color} are debuffed"},
	{"id": "pattern_ban", "name": "Pattern Ban", "desc": "All {pat} flags are debuffed"},
	{"id": "austerity", "name": "Austerity", "desc": "No retires allowed this round"},
	{"id": "short_session", "name": "Short Session", "desc": "You start with one fewer hand"},
	{"id": "red_tape", "name": "Red Tape", "desc": "Hand size is reduced by 2"},
	{"id": "quorum", "name": "Quorum", "desc": "You must raise exactly 5 flags"},
	{"id": "sanctions", "name": "Sanctions", "desc": "Lose $1 for every flag you raise"},
	{"id": "iron_wall", "name": "Iron Wall", "desc": "Target score is x3 instead of x2"},
]

const BAN_COLORS := ["red", "blue", "green", "white", "yellow"]


## Picks one crisis per ante, avoiding repeats until the list runs out.
static func plan(rng: RandomNumberGenerator, antes: int) -> Array:
	var out := []
	var bag := []
	for a in antes:
		if bag.is_empty():
			bag = LIST.duplicate(true)
			for i in range(bag.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var tmp = bag[i]
				bag[i] = bag[j]
				bag[j] = tmp
		var d: Dictionary = bag.pop_back()
		d["cont"] = FlagData.CONTINENTS[rng.randi_range(0, FlagData.CONTINENTS.size() - 1)]
		d["color"] = BAN_COLORS[rng.randi_range(0, BAN_COLORS.size() - 1)]
		d["pat"] = FlagData.PATTERNS[rng.randi_range(0, FlagData.PATTERNS.size() - 1)]
		d["desc"] = String(d["desc"]).format({"cont": d["cont"], "color": d["color"], "pat": d["pat"]})
		out.append(d)
	return out
