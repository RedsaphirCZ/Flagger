extends Node
## Run state and every game rule. Screens read from here and animate the
## results; no rule lives in the UI.

const FlagData := preload("res://scripts/data/flag_data.gd")
const HandData := preload("res://scripts/data/hand_data.gd")
const DipData := preload("res://scripts/data/diplomat_data.gd")
const ConsData := preload("res://scripts/data/consumable_data.gd")
const CrisisData := preload("res://scripts/data/crisis_data.gd")

const MAX_ANTE := 8
const ANTE_TARGETS := [250, 700, 1600, 4000, 8500, 16000, 28000, 45000]
const BLIND_NAMES := ["Briefing", "Summit", "Crisis"]
const BLIND_MULT := [1.0, 1.5, 2.0]
const BLIND_REWARD := [3, 4, 5]
const MIN_DECK := 15
const BASE_REROLL := 5

var rng := RandomNumberGenerator.new()
var settings := {"crt": true}

# --- run ---------------------------------------------------------------
var run_active := false
var ante := 1
var blind := 0
var money := 4
var deck: Array = []          # card dicts: {uid, flag, stamp}
var diplomats: Array = []     # {id, state}
var consumables: Array = []   # {id}
var hand_levels := {}
var hand_counts := {}
var max_diplomats := 5
var max_consumables := 2
var base_hands := 4
var base_discards := 3
var base_hand_size := 8
var treaties_used := 0
var crisis_plan: Array = []
var stats := {}
var _uid := 0

# --- round -------------------------------------------------------------
var in_round := false
var draw_pile: Array = []
var hand: Array = []
var round_score := 0
var target := 0
var hands_left := 0
var discards_left := 0
var hand_size := 8
var discarded_this_round := 0
var crisis: Dictionary = {}

# --- shop --------------------------------------------------------------
var shop_items: Array = []
var reroll_cost := BASE_REROLL


func _ready() -> void:
	rng.randomize()


func new_run(seed_value: int = -1) -> void:
	if seed_value < 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	ante = 1
	blind = 0
	money = 4
	_uid = 0
	deck.clear()
	for id in FlagData.ids():
		deck.append(make_card(id))
	diplomats.clear()
	consumables.clear()
	hand_levels.clear()
	hand_counts.clear()
	for h in HandData.ORDER:
		hand_levels[h] = 1
		hand_counts[h] = 0
	treaties_used = 0
	crisis_plan = CrisisData.plan(rng, MAX_ANTE)
	stats = {"best_hand": 0, "hands": 0, "rounds_won": 0}
	reroll_cost = BASE_REROLL
	shop_items.clear()
	in_round = false
	run_active = true


func make_card(flag_id: String, stamp: String = "") -> Dictionary:
	_uid += 1
	return {"uid": _uid, "flag": flag_id, "stamp": stamp}


func flag_of(card: Dictionary) -> Dictionary:
	return FlagData.get_flag(card["flag"])


# --- blinds ------------------------------------------------------------

func crisis_for_ante(a: int) -> Dictionary:
	return crisis_plan[clampi(a, 1, MAX_ANTE) - 1]


func blind_target(b: int) -> int:
	var m: float = BLIND_MULT[b]
	if b == 2 and crisis_for_ante(ante)["id"] == "iron_wall":
		m = 3.0
	return int(ANTE_TARGETS[clampi(ante, 1, MAX_ANTE) - 1] * m)


func blind_info(b: int) -> Dictionary:
	var info := {
		"index": b,
		"name": BLIND_NAMES[b],
		"target": blind_target(b),
		"reward": BLIND_REWARD[b],
		"crisis": {},
	}
	if b == 2:
		info["crisis"] = crisis_for_ante(ante)
	return info


# --- round flow --------------------------------------------------------

func start_round() -> void:
	crisis = crisis_for_ante(ante) if blind == 2 else {}
	target = blind_target(blind)
	hands_left = base_hands
	discards_left = base_discards
	hand_size = base_hand_size
	match crisis.get("id", ""):
		"austerity":
			discards_left = 0
		"short_session":
			hands_left -= 1
		"red_tape":
			hand_size -= 2
	round_score = 0
	discarded_this_round = 0
	draw_pile = deck.duplicate()
	_shuffle(draw_pile)
	hand.clear()
	in_round = true


func draw_cards() -> Array:
	var drawn := []
	while hand.size() < hand_size and not draw_pile.is_empty():
		var c = draw_pile.pop_back()
		hand.append(c)
		drawn.append(c)
	return drawn


func is_debuffed(card: Dictionary) -> bool:
	if crisis.is_empty():
		return false
	var f := flag_of(card)
	match crisis["id"]:
		"embargo":
			return f["cont"] == crisis["cont"]
		"color_ban":
			return crisis["color"] in f["colors"]
		"pattern_ban":
			return f["pat"] == crisis["pat"]
	return false


func play_error(cards: Array) -> String:
	if cards.is_empty():
		return "Select flags to raise"
	if cards.size() > 5:
		return "Raise at most 5 flags"
	if crisis.get("id", "") == "quorum" and cards.size() != 5:
		return "Quorum: raise exactly 5"
	return ""


## Works out which formation a set of flags makes and which flags score.
func evaluate(cards: Array) -> Dictionary:
	var by_pat := {}
	var conts := {}
	for i in cards.size():
		var f := flag_of(cards[i])
		if not by_pat.has(f["pat"]):
			by_pat[f["pat"]] = []
		by_pat[f["pat"]].append(i)
		conts[f["cont"]] = true
	var groups: Array = by_pat.values()
	groups.sort_custom(func(a, b): return a.size() > b.size())
	var n := cards.size()
	var top: int = groups[0].size() if groups.size() > 0 else 0
	var second: int = groups[1].size() if groups.size() > 1 else 0
	var contains := {"lone": true}
	if top >= 2:
		contains["twin"] = true
	if top >= 2 and second >= 2:
		contains["double"] = true
	if top >= 3:
		contains["triple"] = true
	if n == 5 and conts.size() == 5:
		contains["world_tour"] = true
	if n == 5 and conts.size() == 1:
		contains["union"] = true
	if top >= 3 and second >= 2:
		contains["coalition"] = true
	if top >= 4:
		contains["quad"] = true
	if top >= 5:
		contains["parade"] = true
	# Score as the most valuable formation the flags make at current levels.
	var hid := "lone"
	var best_v := -1
	for h in HandData.ORDER:
		if contains.has(h):
			var lvl: int = hand_levels.get(h, 1)
			var v := HandData.chips(h, lvl) * HandData.mult(h, lvl)
			if v >= best_v:
				best_v = v
				hid = h
	var scoring := []
	match hid:
		"parade", "coalition", "union", "world_tour":
			for i in n:
				scoring.append(i)
		"quad", "triple", "twin":
			scoring = groups[0].duplicate()
		"double":
			scoring = groups[0] + groups[1]
		_:
			var best := 0
			for i in n:
				if int(flag_of(cards[i])["chips"]) > int(flag_of(cards[best])["chips"]):
					best = i
			if n > 0:
				scoring = [best]
	scoring.sort()
	return {"hand_id": hid, "scoring": scoring, "contains": contains}


func preview(cards: Array) -> Dictionary:
	var ev := evaluate(cards)
	var h: String = ev["hand_id"]
	var lvl: int = hand_levels[h]
	return {"hand_id": h, "name": HandData.hname(h), "lvl": lvl,
		"chips": HandData.chips(h, lvl), "mult": HandData.mult(h, lvl), "scoring": ev["scoring"]}


## Scores a raised hand and applies every consequence. Returns an ordered
## list of events for the UI to animate, each carrying the running totals.
func play_hand(cards: Array) -> Dictionary:
	for c in cards:
		hand.erase(c)
	hands_left -= 1
	var ev := evaluate(cards)
	var hid: String = ev["hand_id"]
	var lvl: int = hand_levels[hid]
	hand_counts[hid] += 1
	stats["hands"] += 1
	var acc := {"chips": float(HandData.chips(hid, lvl)), "mult": float(HandData.mult(hid, lvl)), "money": 0}
	var base_chips: int = int(acc["chips"])
	var base_mult: int = int(acc["mult"])
	var events := []
	var flags := []
	for c in cards:
		flags.append(flag_of(c))
	var ctx := {
		"hand_id": hid, "contains": ev["contains"], "played": flags, "n": cards.size(),
		"final": hands_left == 0, "rng": rng, "discarded": discarded_this_round,
		"draw_left": draw_pile.size(), "treaties": treaties_used,
	}
	for di in diplomats.size():
		var msg := DipData.before_hand(diplomats[di], ctx)
		if msg != "":
			events.append(_event("note", -1, di, msg, "note", acc))
	var bearer := diplomat_index("flag_bearer")
	var scoring: Array = ev["scoring"]
	for k in scoring.size():
		var idx: int = scoring[k]
		var card: Dictionary = cards[idx]
		var reps := 2 if (k == 0 and bearer >= 0) else 1
		for rep in reps:
			if rep == 1:
				events.append(_event("note", idx, bearer, "Again!", "note", acc))
			if is_debuffed(card):
				events.append(_event("debuff", idx, -1, "Debuffed", "note", acc))
				break
			var f := flag_of(card)
			_apply({"chips": f["chips"]}, idx, -1, events, acc)
			match card.get("stamp", ""):
				"gold":
					_apply({"money": 2}, idx, -1, events, acc)
				"wax":
					_apply({"mult": 4}, idx, -1, events, acc)
				"silver":
					_apply({"xmult": 1.5}, idx, -1, events, acc)
				"ink":
					_apply({"chips": 30}, idx, -1, events, acc)
			for di in diplomats.size():
				var r := DipData.on_card(diplomats[di], f)
				if not r.is_empty():
					_apply(r, idx, di, events, acc)
	for di in diplomats.size():
		var r := DipData.on_hand(diplomats[di], ctx)
		if not r.is_empty():
			_apply(r, -1, di, events, acc)
	var total := int(floor(float(acc["chips"]) * float(acc["mult"])))
	round_score += total
	stats["best_hand"] = maxi(int(stats["best_hand"]), total)
	money += int(acc["money"])
	if crisis.get("id", "") == "sanctions":
		var loss := mini(money, cards.size())
		money -= loss
		if loss > 0:
			events.append(_event("crisis", -1, -1, "-$%d" % loss, "money", acc))
	return {
		"hand_id": hid, "lvl": lvl, "scoring": scoring, "events": events, "total": total,
		"base_chips": base_chips, "base_mult": base_mult,
	}


func _event(t: String, card_idx: int, dip_idx: int, text: String, kind: String, acc: Dictionary) -> Dictionary:
	return {"t": t, "card": card_idx, "dip": dip_idx, "text": text, "kind": kind,
		"chips": acc["chips"], "mult": acc["mult"]}


func _apply(r: Dictionary, card_idx: int, dip_idx: int, events: Array, acc: Dictionary) -> void:
	var t := "card" if card_idx >= 0 else "dip"
	if r.has("chips"):
		acc["chips"] = float(acc["chips"]) + float(r["chips"])
		events.append(_event(t, card_idx, dip_idx, "+%d" % int(r["chips"]), "chips", acc))
	if r.has("mult"):
		acc["mult"] = float(acc["mult"]) + float(r["mult"])
		events.append(_event(t, card_idx, dip_idx, "+%d Mult" % int(r["mult"]), "mult", acc))
	if r.has("xmult"):
		acc["mult"] = float(acc["mult"]) * float(r["xmult"])
		events.append(_event(t, card_idx, dip_idx, "x%s Mult" % DipData._fmt_x(float(r["xmult"])), "xmult", acc))
	if r.has("money"):
		acc["money"] = int(acc["money"]) + int(r["money"])
		events.append(_event(t, card_idx, dip_idx, "+$%d" % int(r["money"]), "money", acc))


func discard_cards(cards: Array) -> void:
	for c in cards:
		hand.erase(c)
	discards_left -= 1
	discarded_this_round += cards.size()


func is_round_won() -> bool:
	return round_score >= target


func is_round_lost() -> bool:
	if is_round_won():
		return false
	return hands_left <= 0 or (hand.is_empty() and draw_pile.is_empty())


func interest_cap() -> int:
	return 10 if has_diplomat("treasurer") else 5


func cash_out_breakdown() -> Array:
	var lines := []
	lines.append({"label": "%s cleared" % blind_display_name(blind), "amount": BLIND_REWARD[blind]})
	if hands_left > 0:
		lines.append({"label": "Unused hands (%d)" % hands_left, "amount": hands_left})
	var interest := mini(int(money / 5.0), interest_cap())
	if interest > 0:
		lines.append({"label": "Interest ($1 per $5)", "amount": interest})
	for d in diplomats:
		var def := DipData.get_def(d["id"])
		if def["kind"] == "econ":
			lines.append({"label": def["name"], "amount": def["round_money"]})
	return lines


func blind_display_name(b: int) -> String:
	if b == 2:
		return "Crisis: " + String(crisis_for_ante(ante)["name"])
	return BLIND_NAMES[b]


func cash_out() -> int:
	var total := 0
	for l in cash_out_breakdown():
		total += int(l["amount"])
	money += total
	stats["rounds_won"] += 1
	in_round = false
	hand.clear()
	blind += 1
	if blind > 2:
		blind = 0
		ante += 1
	reroll_cost = BASE_REROLL
	roll_shop()
	return total


func is_victory() -> bool:
	return ante > MAX_ANTE


func round_number() -> int:
	return (ante - 1) * 3 + blind + 1


func most_played_hand() -> String:
	var best := ""
	var n := 0
	for h in HandData.ORDER:
		if int(hand_counts.get(h, 0)) > n:
			n = hand_counts[h]
			best = h
	return HandData.hname(best) if best != "" else "-"


# --- diplomats & shop --------------------------------------------------

func has_diplomat(id: String) -> bool:
	return diplomat_index(id) >= 0


func diplomat_index(id: String) -> int:
	for i in diplomats.size():
		if diplomats[i]["id"] == id:
			return i
	return -1


func roll_shop() -> void:
	shop_items.clear()
	for i in 2:
		shop_items.append(_roll_dip_offer())
	for i in 2:
		shop_items.append(_roll_cons_offer())


func _roll_dip_offer() -> Dictionary:
	var r := rng.randf()
	var rarity := 0 if r < 0.66 else (1 if r < 0.93 else 2)
	var taken := {}
	for d in diplomats:
		taken[d["id"]] = true
	for it in shop_items:
		if it["kind"] == "dip":
			taken[it["id"]] = true
	var pool := []
	for d in DipData.LIST:
		if int(d["rarity"]) == rarity and not taken.has(d["id"]):
			pool.append(d)
	if pool.is_empty():
		for d in DipData.LIST:
			if not taken.has(d["id"]):
				pool.append(d)
	if pool.is_empty():
		pool = DipData.LIST.duplicate()
	var pick: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	return {"kind": "dip", "id": pick["id"], "cost": pick["cost"], "sold": false}


func _roll_cons_offer() -> Dictionary:
	var ids: Array = ConsData.treaty_ids() if rng.randf() < 0.55 else ConsData.edict_ids()
	var id: String = ids[rng.randi_range(0, ids.size() - 1)]
	return {"kind": "cons", "id": id, "cost": ConsData.get_def(id)["cost"], "sold": false}


func reroll_shop() -> bool:
	if money < reroll_cost:
		return false
	money -= reroll_cost
	reroll_cost += 1
	roll_shop()
	return true


func buy(i: int) -> String:
	var it: Dictionary = shop_items[i]
	if it["sold"]:
		return "Sold out"
	if money < int(it["cost"]):
		return "Not enough money"
	if it["kind"] == "dip":
		if diplomats.size() >= max_diplomats:
			return "No free diplomat slot"
		diplomats.append({"id": it["id"], "state": {}})
	else:
		if consumables.size() >= max_consumables:
			return "No free dispatch slot"
		consumables.append({"id": it["id"]})
	money -= int(it["cost"])
	it["sold"] = true
	return ""


func sell_diplomat(i: int) -> int:
	var v := DipData.sell_value(diplomats[i]["id"])
	money += v
	diplomats.remove_at(i)
	return v


func sell_consumable(i: int) -> int:
	consumables.remove_at(i)
	money += 1
	return 1


func can_use(i: int, selected: Array) -> String:
	var def := ConsData.get_def(consumables[i]["id"])
	if def["kind"] == "treaty":
		return ""
	if def["id"] == "windfall":
		return "" if money > 0 else "You have no money"
	if not in_round:
		return "Use it during a round"
	if selected.is_empty():
		return "Select flags first"
	if selected.size() > int(def["max"]):
		return "Select at most %d" % int(def["max"])
	if def["id"] == "exile" and deck.size() - selected.size() < MIN_DECK:
		return "Deck can't go below %d" % MIN_DECK
	return ""


func use_consumable(i: int, selected: Array) -> Dictionary:
	var def := ConsData.get_def(consumables[i]["id"])
	consumables.remove_at(i)
	var res := {"id": def["id"], "kind": def["kind"], "msg": "", "added": [], "removed": [], "stamped": []}
	if def["kind"] == "treaty":
		var h: String = def["hand"]
		hand_levels[h] += 1
		treaties_used += 1
		res["msg"] = "%s Lv.%d" % [HandData.hname(h), hand_levels[h]]
		return res
	match def["id"]:
		"windfall":
			var g := mini(money, 15)
			money += g
			res["msg"] = "+$%d" % g
		"annex":
			var src: Dictionary = selected[0]
			var c := make_card(src["flag"], src.get("stamp", ""))
			deck.append(c)
			hand.append(c)
			res["added"] = [c]
			res["msg"] = "Annexed!"
		"exile":
			for c in selected:
				deck.erase(c)
				hand.erase(c)
			res["removed"] = selected.duplicate()
			res["msg"] = "Exiled!"
		_:
			for c in selected:
				c["stamp"] = def["stamp"]
			res["stamped"] = selected.duplicate()
			res["msg"] = String(ConsData.STAMPS[def["stamp"]]["name"]) + "!"
	return res


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
