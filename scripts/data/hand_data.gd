extends RefCounted
## Formations: the "poker hands" of Flagger. Ordered weakest to strongest.

## Ordered by base value; ties in evaluation go to the later entry.
const ORDER := ["lone", "twin", "double", "triple", "coalition", "world_tour", "quad", "union", "parade"]

const HANDS := {
	"lone": {"name": "Lone Flag", "chips": 5, "mult": 1, "lc": 10, "lm": 1,
		"desc": "Only your highest flag scores"},
	"twin": {"name": "Twin Banners", "chips": 10, "mult": 2, "lc": 15, "lm": 1,
		"desc": "Two flags of the same pattern"},
	"double": {"name": "Double Alliance", "chips": 20, "mult": 2, "lc": 20, "lm": 1,
		"desc": "Two different matching pairs of patterns"},
	"triple": {"name": "Triple Standard", "chips": 25, "mult": 3, "lc": 20, "lm": 2,
		"desc": "Three flags of the same pattern"},
	"world_tour": {"name": "World Tour", "chips": 35, "mult": 4, "lc": 30, "lm": 3,
		"desc": "Five flags from five different continents"},
	"union": {"name": "Continental Union", "chips": 50, "mult": 5, "lc": 25, "lm": 3,
		"desc": "Five flags from the same continent"},
	"coalition": {"name": "Coalition", "chips": 30, "mult": 3, "lc": 20, "lm": 2,
		"desc": "Three of one pattern and two of another"},
	"quad": {"name": "Quad Standard", "chips": 50, "mult": 5, "lc": 30, "lm": 3,
		"desc": "Four flags of the same pattern"},
	"parade": {"name": "Grand Parade", "chips": 80, "mult": 8, "lc": 40, "lm": 4,
		"desc": "Five flags of the same pattern"},
}


static func chips(h: String, lvl: int) -> int:
	return int(HANDS[h]["chips"]) + int(HANDS[h]["lc"]) * (lvl - 1)


static func mult(h: String, lvl: int) -> int:
	return int(HANDS[h]["mult"]) + int(HANDS[h]["lm"]) * (lvl - 1)


static func hname(h: String) -> String:
	return HANDS[h]["name"]
