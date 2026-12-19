extends RefCounted
## The deck: 40 real-world flags, simplified for drawing.
##
## Gameplay attributes per flag:
##   cont    - continent (acts like a suit)
##   pat     - pattern family (acts like a rank: pairs, triples... match on it)
##   colors  - colour tags used by Diplomats and Crises
## Art is a list of layers in normalised flag coordinates (0..1 on both axes,
## radii and line widths are fractions of the flag's height).

const PATTERNS := ["Stripes", "Bars", "Cross", "Disc", "Star", "Wedge"]
const PAT_CHIPS := {"Stripes": 3, "Bars": 4, "Disc": 5, "Cross": 6, "Star": 7, "Wedge": 8}
const PAT_DESC := {
	"Stripes": "horizontal bands",
	"Bars": "vertical bands",
	"Cross": "a cross or saltire",
	"Disc": "a disc, sun or wheel",
	"Star": "one or more stars",
	"Wedge": "a triangle at the hoist",
}
const CONTINENTS := ["Europe", "Asia", "Africa", "Americas", "Oceania"]
const CONT_COLORS := {
	"Europe": "4f6bed", "Asia": "d9404f", "Africa": "e39a2d", "Americas": "2fae63", "Oceania": "1fa9b8",
}
const COLOR_NAMES := ["red", "white", "blue", "green", "yellow", "black", "orange"]
const SWATCH := {
	"red": "e03a3e", "white": "f4f1e8", "blue": "2f6fd6", "green": "2fa35a",
	"yellow": "f5c518", "black": "26262b", "orange": "f08a24",
}

const W := "f7f5ee"
const K := "1b1b1f"

const FLAGS := {
	# --- Europe ---------------------------------------------------------
	"fra": {"name": "France", "short": "France", "cont": "Europe", "pat": "Bars",
		"colors": ["blue", "white", "red"],
		"art": [{"t": "vb", "c": ["0055a4", W, "ef4135"]}]},
	"ita": {"name": "Italy", "short": "Italy", "cont": "Europe", "pat": "Bars",
		"colors": ["green", "white", "red"],
		"art": [{"t": "vb", "c": ["009246", W, "ce2b37"]}]},
	"deu": {"name": "Germany", "short": "Germany", "cont": "Europe", "pat": "Stripes",
		"colors": ["black", "red", "yellow"],
		"art": [{"t": "hb", "c": ["000000", "dd0000", "ffce00"]}]},
	"nld": {"name": "Netherlands", "short": "Netherlands", "cont": "Europe", "pat": "Stripes",
		"colors": ["red", "white", "blue"],
		"art": [{"t": "hb", "c": ["ae1c28", W, "21468b"]}]},
	"swe": {"name": "Sweden", "short": "Sweden", "cont": "Europe", "pat": "Cross",
		"colors": ["blue", "yellow"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "006aa7"},
			{"t": "rect", "r": [0.3125, 0.0, 0.125, 1.0], "c": "fecc00"},
			{"t": "rect", "r": [0.0, 0.4, 1.0, 0.2], "c": "fecc00"}]},
	"dnk": {"name": "Denmark", "short": "Denmark", "cont": "Europe", "pat": "Cross",
		"colors": ["red", "white"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "c8102e"},
			{"t": "rect", "r": [0.324, 0.0, 0.108, 1.0], "c": W},
			{"t": "rect", "r": [0.0, 0.4286, 1.0, 0.1429], "c": W}]},
	"che": {"name": "Switzerland", "short": "Switzerland", "cont": "Europe", "pat": "Cross",
		"colors": ["red", "white"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "da291c"},
			{"t": "rect", "r": [0.4333, 0.2, 0.1333, 0.6], "c": W},
			{"t": "rect", "r": [0.3, 0.4, 0.4, 0.2], "c": W}]},
	"cze": {"name": "Czechia", "short": "Czechia", "cont": "Europe", "pat": "Wedge",
		"colors": ["white", "red", "blue"],
		"art": [{"t": "hb", "c": [W, "d7141a"]},
			{"t": "poly", "pts": [[0.0, 0.0], [0.5, 0.5], [0.0, 1.0]], "c": "11457e"}]},
	# --- Asia -----------------------------------------------------------
	"jpn": {"name": "Japan", "short": "Japan", "cont": "Asia", "pat": "Disc",
		"colors": ["white", "red"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": W},
			{"t": "disc", "p": [0.5, 0.5], "r": 0.3, "c": "bc002d"}]},
	"bgd": {"name": "Bangladesh", "short": "Bangladesh", "cont": "Asia", "pat": "Disc",
		"colors": ["green", "red"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "006a4e"},
			{"t": "disc", "p": [0.45, 0.5], "r": 0.3, "c": "f42a41"}]},
	"lao": {"name": "Laos", "short": "Laos", "cont": "Asia", "pat": "Disc",
		"colors": ["red", "blue", "white"],
		"art": [{"t": "hb", "c": ["ce1126", "002868", "ce1126"], "w": [1, 2, 1]},
			{"t": "disc", "p": [0.5, 0.5], "r": 0.2, "c": W}]},
	"ind": {"name": "India", "short": "India", "cont": "Asia", "pat": "Disc",
		"colors": ["orange", "white", "green", "blue"],
		"art": [{"t": "hb", "c": ["ff9933", W, "138808"]},
			{"t": "ring", "p": [0.5, 0.5], "r": 0.13, "w": 0.03, "c": "000080"},
			{"t": "disc", "p": [0.5, 0.5], "r": 0.035, "c": "000080"}]},
	"vnm": {"name": "Vietnam", "short": "Vietnam", "cont": "Asia", "pat": "Star",
		"colors": ["red", "yellow"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "da251d"},
			{"t": "star", "p": [0.5, 0.5], "r": 0.3, "c": "ffcd00"}]},
	"idn": {"name": "Indonesia", "short": "Indonesia", "cont": "Asia", "pat": "Stripes",
		"colors": ["red", "white"],
		"art": [{"t": "hb", "c": ["ce1126", W]}]},
	"tha": {"name": "Thailand", "short": "Thailand", "cont": "Asia", "pat": "Stripes",
		"colors": ["red", "white", "blue"],
		"art": [{"t": "hb", "c": ["a51931", W, "2d2a4a", W, "a51931"], "w": [1, 1, 2, 1, 1]}]},
	"phl": {"name": "Philippines", "short": "Philippines", "cont": "Asia", "pat": "Wedge",
		"colors": ["blue", "red", "white", "yellow"],
		"art": [{"t": "hb", "c": ["0038a8", "ce1126"]},
			{"t": "poly", "pts": [[0.0, 0.0], [0.433, 0.5], [0.0, 1.0]], "c": W},
			{"t": "disc", "p": [0.15, 0.5], "r": 0.09, "c": "fcd116"},
			{"t": "star", "p": [0.05, 0.11], "r": 0.045, "c": "fcd116"},
			{"t": "star", "p": [0.05, 0.89], "r": 0.045, "c": "fcd116"},
			{"t": "star", "p": [0.35, 0.5], "r": 0.045, "c": "fcd116"}]},
	# --- Africa ---------------------------------------------------------
	"nga": {"name": "Nigeria", "short": "Nigeria", "cont": "Africa", "pat": "Bars",
		"colors": ["green", "white"],
		"art": [{"t": "vb", "c": ["008751", W, "008751"]}]},
	"mli": {"name": "Mali", "short": "Mali", "cont": "Africa", "pat": "Bars",
		"colors": ["green", "yellow", "red"],
		"art": [{"t": "vb", "c": ["14b53a", "fcd116", "ce1126"]}]},
	"gha": {"name": "Ghana", "short": "Ghana", "cont": "Africa", "pat": "Star",
		"colors": ["red", "yellow", "green", "black"],
		"art": [{"t": "hb", "c": ["ce1126", "fcd116", "006b3f"]},
			{"t": "star", "p": [0.5, 0.5], "r": 0.17, "c": K}]},
	"som": {"name": "Somalia", "short": "Somalia", "cont": "Africa", "pat": "Star",
		"colors": ["blue", "white"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "4189dd"},
			{"t": "star", "p": [0.5, 0.5], "r": 0.3, "c": W}]},
	"gab": {"name": "Gabon", "short": "Gabon", "cont": "Africa", "pat": "Stripes",
		"colors": ["green", "yellow", "blue"],
		"art": [{"t": "hb", "c": ["009e60", "fcd116", "3a75c4"]}]},
	"ner": {"name": "Niger", "short": "Niger", "cont": "Africa", "pat": "Disc",
		"colors": ["orange", "white", "green"],
		"art": [{"t": "hb", "c": ["e05206", W, "0db02b"]},
			{"t": "disc", "p": [0.5, 0.5], "r": 0.12, "c": "e05206"}]},
	"sdn": {"name": "Sudan", "short": "Sudan", "cont": "Africa", "pat": "Wedge",
		"colors": ["red", "white", "black", "green"],
		"art": [{"t": "hb", "c": ["d21034", W, K]},
			{"t": "poly", "pts": [[0.0, 0.0], [0.36, 0.5], [0.0, 1.0]], "c": "007229"}]},
	"bwa": {"name": "Botswana", "short": "Botswana", "cont": "Africa", "pat": "Stripes",
		"colors": ["blue", "white", "black"],
		"art": [{"t": "hb", "c": ["75aadb", W, K, W, "75aadb"], "w": [9, 1, 4, 1, 9]}]},
	# --- Americas -------------------------------------------------------
	"per": {"name": "Peru", "short": "Peru", "cont": "Americas", "pat": "Bars",
		"colors": ["red", "white"],
		"art": [{"t": "vb", "c": ["d91023", W, "d91023"]}]},
	"mex": {"name": "Mexico", "short": "Mexico", "cont": "Americas", "pat": "Bars",
		"colors": ["green", "white", "red"],
		"art": [{"t": "vb", "c": ["006847", W, "ce1126"]},
			{"t": "disc", "p": [0.5, 0.5], "r": 0.13, "c": "8c5a2b"},
			{"t": "ring", "p": [0.5, 0.5], "r": 0.15, "w": 0.03, "c": "4f7a28"}]},
	"col": {"name": "Colombia", "short": "Colombia", "cont": "Americas", "pat": "Stripes",
		"colors": ["yellow", "blue", "red"],
		"art": [{"t": "hb", "c": ["fcd116", "003893", "ce1126"], "w": [2, 1, 1]}]},
	"arg": {"name": "Argentina", "short": "Argentina", "cont": "Americas", "pat": "Disc",
		"colors": ["blue", "white", "yellow"],
		"art": [{"t": "hb", "c": ["74acdf", W, "74acdf"]},
			{"t": "disc", "p": [0.5, 0.5], "r": 0.1, "c": "f6b40e"}]},
	"bra": {"name": "Brazil", "short": "Brazil", "cont": "Americas", "pat": "Disc",
		"colors": ["green", "yellow", "blue"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "009c3b"},
			{"t": "poly", "pts": [[0.085, 0.5], [0.5, 0.085], [0.915, 0.5], [0.5, 0.915]], "c": "ffdf00"},
			{"t": "disc", "p": [0.5, 0.5], "r": 0.25, "c": "002776"},
			{"t": "line", "a": [0.37, 0.45], "b": [0.63, 0.55], "w": 0.045, "c": W}]},
	"chl": {"name": "Chile", "short": "Chile", "cont": "Americas", "pat": "Star",
		"colors": ["white", "red", "blue"],
		"art": [{"t": "hb", "c": [W, "d52b1e"]},
			{"t": "rect", "r": [0.0, 0.0, 0.3333, 0.5], "c": "0039a6"},
			{"t": "star", "p": [0.1667, 0.25], "r": 0.12, "c": W}]},
	"cub": {"name": "Cuba", "short": "Cuba", "cont": "Americas", "pat": "Wedge",
		"colors": ["blue", "white", "red"],
		"art": [{"t": "hb", "c": ["002a8f", W, "002a8f", W, "002a8f"]},
			{"t": "poly", "pts": [[0.0, 0.0], [0.433, 0.5], [0.0, 1.0]], "c": "cf142b"},
			{"t": "star", "p": [0.15, 0.5], "r": 0.12, "c": W}]},
	"jam": {"name": "Jamaica", "short": "Jamaica", "cont": "Americas", "pat": "Cross",
		"colors": ["green", "black", "yellow"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "009b3a"},
			{"t": "poly", "pts": [[0.0, 0.0], [0.5, 0.5], [0.0, 1.0]], "c": K},
			{"t": "poly", "pts": [[1.0, 0.0], [0.5, 0.5], [1.0, 1.0]], "c": K},
			{"t": "line", "a": [0.0, 0.0], "b": [1.0, 1.0], "w": 0.13, "c": "fed100"},
			{"t": "line", "a": [0.0, 1.0], "b": [1.0, 0.0], "w": 0.13, "c": "fed100"}]},
	# --- Oceania --------------------------------------------------------
	"plw": {"name": "Palau", "short": "Palau", "cont": "Oceania", "pat": "Disc",
		"colors": ["blue", "yellow"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "4aadd6"},
			{"t": "disc", "p": [0.45, 0.5], "r": 0.3, "c": "ffde00"}]},
	"kir": {"name": "Kiribati", "short": "Kiribati", "cont": "Oceania", "pat": "Disc",
		"colors": ["red", "yellow", "blue", "white"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "ce1126"},
			{"t": "disc", "p": [0.5, 0.56], "r": 0.22, "c": "fcd116"},
			{"t": "hb", "c": ["003f87", W, "003f87", W, "003f87", W], "y0": 0.56, "y1": 1.0}]},
	"nru": {"name": "Nauru", "short": "Nauru", "cont": "Oceania", "pat": "Star",
		"colors": ["blue", "yellow", "white"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "002b7f"},
			{"t": "rect", "r": [0.0, 0.46, 1.0, 0.08], "c": "ffc61e"},
			{"t": "star", "p": [0.25, 0.73], "r": 0.12, "n": 12, "c": W}]},
	"fsm": {"name": "Micronesia", "short": "Micronesia", "cont": "Oceania", "pat": "Star",
		"colors": ["blue", "white"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "75b2dd"},
			{"t": "star", "p": [0.5, 0.22], "r": 0.09, "c": W},
			{"t": "star", "p": [0.5, 0.78], "r": 0.09, "c": W},
			{"t": "star", "p": [0.36, 0.5], "r": 0.09, "c": W},
			{"t": "star", "p": [0.64, 0.5], "r": 0.09, "c": W}]},
	"wsm": {"name": "Samoa", "short": "Samoa", "cont": "Oceania", "pat": "Star",
		"colors": ["red", "blue", "white"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "ce1126"},
			{"t": "rect", "r": [0.0, 0.0, 0.5, 0.5], "c": "002b7f"},
			{"t": "star", "p": [0.25, 0.1], "r": 0.055, "c": W},
			{"t": "star", "p": [0.16, 0.24], "r": 0.055, "c": W},
			{"t": "star", "p": [0.35, 0.2], "r": 0.055, "c": W},
			{"t": "star", "p": [0.25, 0.4], "r": 0.065, "c": W},
			{"t": "star", "p": [0.3, 0.3], "r": 0.035, "c": W}]},
	"png": {"name": "Papua New Guinea", "short": "P. N. Guinea", "cont": "Oceania", "pat": "Star",
		"colors": ["red", "black", "yellow", "white"],
		"art": [{"t": "poly", "pts": [[0.0, 0.0], [1.0, 0.0], [1.0, 1.0]], "c": "ce1126"},
			{"t": "poly", "pts": [[0.0, 0.0], [1.0, 1.0], [0.0, 1.0]], "c": K},
			{"t": "poly", "pts": [[0.56, 0.4], [0.7, 0.16], [0.86, 0.18], [0.75, 0.29], [0.82, 0.42], [0.68, 0.33]], "c": "fcd116"},
			{"t": "star", "p": [0.2, 0.52], "r": 0.05, "c": W},
			{"t": "star", "p": [0.12, 0.7], "r": 0.05, "c": W},
			{"t": "star", "p": [0.29, 0.68], "r": 0.05, "c": W},
			{"t": "star", "p": [0.2, 0.88], "r": 0.05, "c": W},
			{"t": "star", "p": [0.25, 0.78], "r": 0.03, "c": W}]},
	"ton": {"name": "Tonga", "short": "Tonga", "cont": "Oceania", "pat": "Cross",
		"colors": ["red", "white"],
		"art": [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "c10000"},
			{"t": "rect", "r": [0.0, 0.0, 0.42, 0.5], "c": W},
			{"t": "rect", "r": [0.17, 0.06, 0.08, 0.38], "c": "c10000"},
			{"t": "rect", "r": [0.085, 0.19, 0.25, 0.12], "c": "c10000"}]},
	"vut": {"name": "Vanuatu", "short": "Vanuatu", "cont": "Oceania", "pat": "Wedge",
		"colors": ["red", "green", "black", "yellow"],
		"art": [{"t": "hb", "c": ["d21034", "009543"]},
			{"t": "line", "a": [0.3, 0.5], "b": [1.0, 0.5], "w": 0.22, "c": K},
			{"t": "line", "a": [0.3, 0.5], "b": [1.0, 0.5], "w": 0.1, "c": "fdce12"},
			{"t": "poly", "pts": [[0.0, -0.08], [0.52, 0.5], [0.0, 1.08]], "c": "fdce12"},
			{"t": "poly", "pts": [[0.0, 0.06], [0.43, 0.5], [0.0, 0.94]], "c": K},
			{"t": "ring", "p": [0.14, 0.5], "r": 0.09, "w": 0.03, "c": "fdce12"}]},
}

static var _cache := {}


## Flag definition with derived fields (id, chips) filled in.
static func get_flag(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var f: Dictionary = FLAGS[id].duplicate()
	f["id"] = id
	f["chips"] = chips_for(f)
	_cache[id] = f
	return f


static func chips_for(f: Dictionary) -> int:
	return int(PAT_CHIPS[f["pat"]]) + 2 * (f["colors"] as Array).size()


static func ids() -> Array:
	return FLAGS.keys()
