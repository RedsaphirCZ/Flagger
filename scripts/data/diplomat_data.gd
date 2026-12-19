extends RefCounted
## Diplomats: passive allies that bend the scoring rules.
##
## kind:
##   card    - triggers on each scored flag matching `cond`, grants `add`
##   hand    - triggers once per raised hand if `cond` holds, grants `add`
##   econ    - pays `round_money` when a round is cleared
##   passive - rule change handled directly by the game (see `special`)
## `special` marks diplomats with bespoke logic in on_hand / before_hand.
## `add` may hold chips (Prestige), mult, xmult and money.

const RARITY_NAMES := ["Common", "Uncommon", "Rare"]
const RARITY_COLORS := ["5b8bd9", "3ccf7a", "c46bff"]

const LIST := [
	# --- Common ----------------------------------------------------------
	{"id": "attache", "name": "Attaché", "rarity": 0, "cost": 3, "kind": "hand", "cond": {}, "add": {"mult": 4},
		"desc": "+4 Mult", "art": {"bg": "2d4a7a", "sash": "e0424f", "icon": "pin", "skin": 0}},
	{"id": "crimson_envoy", "name": "Crimson Envoy", "rarity": 0, "cost": 4, "kind": "card",
		"cond": {"color": "red"}, "add": {"mult": 3},
		"desc": "Scored flags containing red give +3 Mult",
		"art": {"bg": "7a2430", "sash": "ff4d5e", "icon": "disc", "skin": 1}},
	{"id": "azure_envoy", "name": "Azure Envoy", "rarity": 0, "cost": 4, "kind": "card",
		"cond": {"color": "blue"}, "add": {"chips": 20},
		"desc": "Scored flags containing blue give +20 Prestige",
		"art": {"bg": "1f3f7a", "sash": "3aa0ff", "icon": "disc", "skin": 2}},
	{"id": "verdant_envoy", "name": "Verdant Envoy", "rarity": 0, "cost": 5, "kind": "card",
		"cond": {"color": "green"}, "add": {"money": 1},
		"desc": "Scored flags containing green earn $1",
		"art": {"bg": "1f5a3a", "sash": "3ccf7a", "icon": "coin", "skin": 3}},
	{"id": "sable_envoy", "name": "Sable Envoy", "rarity": 0, "cost": 4, "kind": "card",
		"cond": {"color": "black"}, "add": {"mult": 5},
		"desc": "Scored flags containing black give +5 Mult",
		"art": {"bg": "2a2a33", "sash": "8f97c4", "icon": "disc", "skin": 0}},
	{"id": "liaison_europe", "name": "Europe Liaison", "rarity": 0, "cost": 4, "kind": "card",
		"cond": {"cont": "Europe"}, "add": {"mult": 4},
		"desc": "Scored Europe flags give +4 Mult",
		"art": {"bg": "2b3a8f", "sash": "4f6bed", "icon": "globe", "skin": 1}},
	{"id": "liaison_asia", "name": "Asia Liaison", "rarity": 0, "cost": 4, "kind": "card",
		"cond": {"cont": "Asia"}, "add": {"mult": 4},
		"desc": "Scored Asia flags give +4 Mult",
		"art": {"bg": "7d2532", "sash": "d9404f", "icon": "globe", "skin": 2}},
	{"id": "liaison_africa", "name": "Africa Liaison", "rarity": 0, "cost": 4, "kind": "card",
		"cond": {"cont": "Africa"}, "add": {"mult": 4},
		"desc": "Scored Africa flags give +4 Mult",
		"art": {"bg": "7a5016", "sash": "e39a2d", "icon": "globe", "skin": 3}},
	{"id": "liaison_americas", "name": "Americas Liaison", "rarity": 0, "cost": 4, "kind": "card",
		"cond": {"cont": "Americas"}, "add": {"mult": 4},
		"desc": "Scored Americas flags give +4 Mult",
		"art": {"bg": "1a5e38", "sash": "2fae63", "icon": "globe", "skin": 0}},
	{"id": "liaison_oceania", "name": "Oceania Liaison", "rarity": 0, "cost": 4, "kind": "card",
		"cond": {"cont": "Oceania"}, "add": {"mult": 4},
		"desc": "Scored Oceania flags give +4 Mult",
		"art": {"bg": "135c66", "sash": "1fa9b8", "icon": "globe", "skin": 1}},
	{"id": "crossroads", "name": "Crossroads Guard", "rarity": 0, "cost": 4, "kind": "card",
		"cond": {"pat": "Cross"}, "add": {"chips": 40},
		"desc": "Scored Cross flags give +40 Prestige",
		"art": {"bg": "3a2f6b", "sash": "f2e8cf", "icon": "Cross", "skin": 2}},
	{"id": "sunrise", "name": "Sunrise Herald", "rarity": 0, "cost": 4, "kind": "card",
		"cond": {"pat": "Disc"}, "add": {"mult": 5},
		"desc": "Scored Disc flags give +5 Mult",
		"art": {"bg": "8a4a1c", "sash": "ffc94a", "icon": "Disc", "skin": 3}},
	{"id": "tailor", "name": "Banner Tailor", "rarity": 0, "cost": 4, "kind": "card",
		"cond": {"pats": ["Stripes", "Bars"]}, "add": {"mult": 3},
		"desc": "Scored Stripes and Bars flags give +3 Mult",
		"art": {"bg": "4a3a6b", "sash": "ff9a3c", "icon": "Stripes", "skin": 0}},
	{"id": "wedge_broker", "name": "Wedge Broker", "rarity": 0, "cost": 5, "kind": "card",
		"cond": {"pat": "Wedge"}, "add": {"money": 2},
		"desc": "Scored Wedge flags earn $2",
		"art": {"bg": "5a4a14", "sash": "ffc94a", "icon": "Wedge", "skin": 1}},
	{"id": "twin_cities", "name": "Twin Cities", "rarity": 0, "cost": 4, "kind": "hand",
		"cond": {"contains": "twin"}, "add": {"mult": 8},
		"desc": "+8 Mult if the raised hand contains Twin Banners",
		"art": {"bg": "2d5a7a", "sash": "f2e8cf", "icon": "pin", "skin": 2}},
	{"id": "double_agent", "name": "Double Agent", "rarity": 0, "cost": 5, "kind": "hand",
		"cond": {"contains": "double"}, "add": {"chips": 80},
		"desc": "+80 Prestige if the raised hand contains Double Alliance",
		"art": {"bg": "26262f", "sash": "3aa0ff", "icon": "eye", "skin": 3}},
	{"id": "minimalist", "name": "Minimalist", "rarity": 0, "cost": 5, "kind": "hand",
		"cond": {"max_cards": 3}, "add": {"mult": 16},
		"desc": "+16 Mult if you raise 3 or fewer flags",
		"art": {"bg": "e8dcc0", "sash": "1a1423", "icon": "pin", "skin": 0}},
	{"id": "pouch", "name": "Diplomatic Pouch", "rarity": 0, "cost": 5, "kind": "econ", "round_money": 4,
		"desc": "Earn $4 when you clear a round",
		"art": {"bg": "5e4a1a", "sash": "ffc94a", "icon": "coin", "skin": 1}},
	{"id": "census", "name": "Census Taker", "rarity": 0, "cost": 5, "kind": "hand", "special": "census",
		"desc": "+2 Prestige for each flag left in the draw pile (now {v})",
		"art": {"bg": "3d4a5e", "sash": "c9d3e0", "icon": "scroll", "skin": 2}},
	{"id": "cartographer", "name": "Cartographer", "rarity": 0, "cost": 5, "kind": "hand", "special": "cartographer",
		"desc": "+12 Prestige for each different continent among raised flags",
		"art": {"bg": "6b5a3a", "sash": "3ccf7a", "icon": "map", "skin": 3}},
	# --- Uncommon --------------------------------------------------------
	{"id": "golden_envoy", "name": "Golden Envoy", "rarity": 1, "cost": 6, "kind": "card",
		"cond": {"color": "yellow"}, "add": {"xmult": 1.25},
		"desc": "Scored flags containing yellow give x1.25 Mult",
		"art": {"bg": "7a6014", "sash": "ffe38a", "icon": "crown", "skin": 0}},
	{"id": "stargazer", "name": "Stargazer", "rarity": 1, "cost": 7, "kind": "card",
		"cond": {"pat": "Star"}, "add": {"xmult": 1.5},
		"desc": "Scored Star flags give x1.5 Mult",
		"art": {"bg": "1c1f4a", "sash": "ffc94a", "icon": "Star", "skin": 1}},
	{"id": "triumvirate", "name": "Triumvirate", "rarity": 1, "cost": 7, "kind": "hand",
		"cond": {"contains": "triple"}, "add": {"xmult": 2.0},
		"desc": "x2 Mult if the raised hand contains Triple Standard",
		"art": {"bg": "5a1f4a", "sash": "ff9a3c", "icon": "crown", "skin": 2}},
	{"id": "vexillologist", "name": "Vexillologist", "rarity": 1, "cost": 6, "kind": "hand", "special": "vexillologist",
		"desc": "+2 Mult for each different colour among raised flags",
		"art": {"bg": "2f5a5a", "sash": "ff4d5e", "icon": "Bars", "skin": 3}},
	{"id": "old_map", "name": "Old Map", "rarity": 1, "cost": 6, "kind": "hand", "special": "old_map",
		"desc": "Gains +4 Prestige every hand you raise (now {v})",
		"art": {"bg": "7a6a4a", "sash": "5a4a2a", "icon": "map", "skin": 0}},
	{"id": "customs", "name": "Customs Officer", "rarity": 1, "cost": 6, "kind": "hand", "special": "customs",
		"desc": "+1 Mult for each flag retired this round (now {v})",
		"art": {"bg": "3a3a4a", "sash": "ffc94a", "icon": "eye", "skin": 1}},
	{"id": "summit_host", "name": "Summit Host", "rarity": 1, "cost": 7, "kind": "hand",
		"cond": {"final": true}, "add": {"xmult": 2.5},
		"desc": "x2.5 Mult on the final hand of the round",
		"art": {"bg": "4a1f2a", "sash": "f2e8cf", "icon": "clock", "skin": 2}},
	{"id": "coin_toss", "name": "Coin Toss", "rarity": 1, "cost": 6, "kind": "hand",
		"cond": {"chance": 3}, "add": {"xmult": 3.0},
		"desc": "1 in 3 chance for x3 Mult",
		"art": {"bg": "2a4a3a", "sash": "ffc94a", "icon": "coin", "skin": 3}},
	{"id": "flag_bearer", "name": "Flag Bearer", "rarity": 1, "cost": 7, "kind": "passive",
		"desc": "Retrigger the first scored flag of every hand",
		"art": {"bg": "6b2a2a", "sash": "f2e8cf", "icon": "pole", "skin": 0}},
	{"id": "treasurer", "name": "Treasurer", "rarity": 1, "cost": 6, "kind": "passive",
		"desc": "Interest cap is raised from $5 to $10",
		"art": {"bg": "4a3a14", "sash": "ffc94a", "icon": "coin", "skin": 1}},
	{"id": "archivist", "name": "Archivist", "rarity": 1, "cost": 6, "kind": "hand", "special": "archivist",
		"desc": "+3 Mult for each Treaty signed this run (now {v})",
		"art": {"bg": "3a2a1a", "sash": "e0424f", "icon": "scroll", "skin": 2}},
	# --- Rare ------------------------------------------------------------
	{"id": "peacekeeper", "name": "Peacekeeper", "rarity": 2, "cost": 8, "kind": "hand",
		"cond": {"contains": "union"}, "add": {"xmult": 3.0},
		"desc": "x3 Mult if the raised hand is a Continental Union",
		"art": {"bg": "1f4a7a", "sash": "f2e8cf", "icon": "globe", "skin": 3}},
	{"id": "globetrotter", "name": "Globetrotter", "rarity": 2, "cost": 8, "kind": "hand",
		"cond": {"contains": "world_tour"}, "add": {"xmult": 3.0},
		"desc": "x3 Mult if the raised hand is a World Tour",
		"art": {"bg": "1a5e5e", "sash": "ffc94a", "icon": "globe", "skin": 0}},
	{"id": "propagandist", "name": "Propagandist", "rarity": 2, "cost": 8, "kind": "hand", "special": "propagandist",
		"desc": "Gains x0.15 Mult every time you raise 5 flags (now {v})",
		"art": {"bg": "6b1a1a", "sash": "1a1423", "icon": "Star", "skin": 1}},
	{"id": "hegemon", "name": "Grand Hegemon", "rarity": 2, "cost": 10, "kind": "hand", "cond": {}, "add": {"xmult": 2.0},
		"desc": "x2 Mult",
		"art": {"bg": "4a1a5e", "sash": "ffc94a", "icon": "crown", "skin": 2}},
]

static var _by_id := {}


static func get_def(id: String) -> Dictionary:
	if _by_id.is_empty():
		for d in LIST:
			_by_id[d["id"]] = d
	return _by_id[id]


static func sell_value(id: String) -> int:
	return maxi(1, int(get_def(id)["cost"]) / 2)


## Description with live values (for scaling diplomats) substituted in.
static func describe(inst: Dictionary) -> String:
	var d := get_def(inst["id"])
	var s: String = d["desc"]
	if s.contains("{v}"):
		s = s.replace("{v}", _value_text(inst))
	return s


static func _value_text(inst: Dictionary) -> String:
	var st: Dictionary = inst.get("state", {})
	match get_def(inst["id"]).get("special", ""):
		"old_map":
			return "+%d Prestige" % int(st.get("chips", 0))
		"customs":
			return "+%d Mult" % Game.discarded_this_round
		"census":
			return "+%d Prestige" % (2 * Game.draw_pile.size())
		"archivist":
			return "+%d Mult" % (3 * Game.treaties_used)
		"propagandist":
			return "x%s Mult" % _fmt_x(1.0 + float(st.get("x", 0.0)))
	return ""


static func _fmt_x(v: float) -> String:
	var s := "%.2f" % v
	while s.ends_with("0"):
		s = s.substr(0, s.length() - 1)
	if s.ends_with("."):
		s = s.substr(0, s.length() - 1)
	return s


## Effect of a diplomat on a single scored flag.
static func on_card(inst: Dictionary, flag: Dictionary) -> Dictionary:
	var d := get_def(inst["id"])
	if d["kind"] != "card":
		return {}
	var cond: Dictionary = d.get("cond", {})
	if cond.has("color") and not (cond["color"] in flag["colors"]):
		return {}
	if cond.has("cont") and flag["cont"] != cond["cont"]:
		return {}
	if cond.has("pat") and flag["pat"] != cond["pat"]:
		return {}
	if cond.has("pats") and not (flag["pat"] in cond["pats"]):
		return {}
	return (d["add"] as Dictionary).duplicate()


## Runs before scoring. Scaling diplomats grow here. Returns a popup text or "".
static func before_hand(inst: Dictionary, ctx: Dictionary) -> String:
	var st: Dictionary = inst["state"]
	match get_def(inst["id"]).get("special", ""):
		"old_map":
			st["chips"] = int(st.get("chips", 0)) + 4
			return "Upgrade!"
		"propagandist":
			if int(ctx["n"]) == 5:
				st["x"] = float(st.get("x", 0.0)) + 0.15
				return "Upgrade!"
	return ""


## Effect of a diplomat once per raised hand, after the flags have scored.
static func on_hand(inst: Dictionary, ctx: Dictionary) -> Dictionary:
	var d := get_def(inst["id"])
	if d["kind"] != "hand":
		return {}
	var st: Dictionary = inst["state"]
	var played: Array = ctx["played"]
	match d.get("special", ""):
		"cartographer":
			var conts := {}
			for f in played:
				conts[f["cont"]] = true
			return {"chips": 12 * conts.size()}
		"vexillologist":
			var cols := {}
			for f in played:
				for c in f["colors"]:
					cols[c] = true
			return {"mult": 2 * cols.size()}
		"old_map":
			return {"chips": int(st.get("chips", 0))}
		"customs":
			return {"mult": int(ctx["discarded"])} if int(ctx["discarded"]) > 0 else {}
		"census":
			return {"chips": 2 * int(ctx["draw_left"])} if int(ctx["draw_left"]) > 0 else {}
		"archivist":
			return {"mult": 3 * int(ctx["treaties"])} if int(ctx["treaties"]) > 0 else {}
		"propagandist":
			var x := float(st.get("x", 0.0))
			return {"xmult": 1.0 + x} if x > 0.0 else {}
	var cond: Dictionary = d.get("cond", {})
	if cond.has("contains") and not (ctx["contains"] as Dictionary).has(cond["contains"]):
		return {}
	if cond.has("max_cards") and played.size() > int(cond["max_cards"]):
		return {}
	if cond.has("final") and not bool(ctx["final"]):
		return {}
	if cond.has("chance"):
		var rng: RandomNumberGenerator = ctx["rng"]
		if rng.randi_range(1, int(cond["chance"])) != 1:
			return {}
	return (d["add"] as Dictionary).duplicate()
