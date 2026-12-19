extends RefCounted
## Dispatches: one-shot consumables. Treaties level up a formation,
## Edicts modify the flags in your deck.

const HandData := preload("res://scripts/data/hand_data.gd")

const TREATY_CITIES := {
	"lone": "Ghent", "twin": "Utrecht", "double": "Vienna", "triple": "Tordesillas",
	"world_tour": "Rome", "union": "Westphalia", "coalition": "Versailles",
	"quad": "Paris", "parade": "Kiel",
}

const STAMPS := {
	"gold": {"name": "Gold Stamp", "letter": "$", "color": "ffc94a", "desc": "Earn $2 when this flag scores"},
	"wax": {"name": "Wax Seal", "letter": "W", "color": "e0424f", "desc": "+4 Mult when this flag scores"},
	"silver": {"name": "Silver Stamp", "letter": "S", "color": "c9d3e0", "desc": "x1.5 Mult when this flag scores"},
	"ink": {"name": "Ink Stamp", "letter": "I", "color": "3aa0ff", "desc": "+30 Prestige when this flag scores"},
}

const EDICTS := {
	"gold_stamp": {"name": "Gold Stamp", "cost": 4, "max": 1, "stamp": "gold",
		"desc": "Stamp 1 selected flag with Gold: earn $2 when it scores"},
	"wax_seal": {"name": "Wax Seal", "cost": 4, "max": 2, "stamp": "wax",
		"desc": "Seal up to 2 selected flags: +4 Mult when they score"},
	"silver_stamp": {"name": "Silver Stamp", "cost": 5, "max": 1, "stamp": "silver",
		"desc": "Stamp 1 selected flag with Silver: x1.5 Mult when it scores"},
	"ink_stamp": {"name": "Ink Stamp", "cost": 4, "max": 2, "stamp": "ink",
		"desc": "Ink up to 2 selected flags: +30 Prestige when they score"},
	"annex": {"name": "Annexation", "cost": 4, "max": 1, "stamp": "",
		"desc": "Add a copy of 1 selected flag to your deck and hand"},
	"exile": {"name": "Exile", "cost": 3, "max": 2, "stamp": "",
		"desc": "Remove up to 2 selected flags from your deck for good"},
	"windfall": {"name": "Windfall", "cost": 4, "max": 0, "stamp": "",
		"desc": "Double your money (max +$15)"},
}


static func get_def(id: String) -> Dictionary:
	if id.begins_with("treaty_"):
		var h := id.substr(7)
		var hd: Dictionary = HandData.HANDS[h]
		return {
			"id": id, "kind": "treaty", "hand": h, "cost": 3, "max": 0,
			"name": "Treaty of %s" % TREATY_CITIES[h],
			"desc": "Level up %s: +%d Prestige and +%d Mult" % [hd["name"], hd["lc"], hd["lm"]],
		}
	var d: Dictionary = EDICTS[id].duplicate()
	d["id"] = id
	d["kind"] = "edict"
	return d


static func treaty_ids() -> Array:
	var out := []
	for h in HandData.ORDER:
		out.append("treaty_" + h)
	return out


static func edict_ids() -> Array:
	return EDICTS.keys()
