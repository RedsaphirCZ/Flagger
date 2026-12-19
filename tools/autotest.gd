extends Node
## Dev harness. Run with:
##   godot --path . -- --autotest [--sim=N] [--shots=/abs/dir]
## --sim plays N whole runs through the rules engine with a greedy bot and
## prints how far they get. --shots drives the real UI and saves screenshots.

const HandData := preload("res://scripts/data/hand_data.gd")
const ConsData := preload("res://scripts/data/consumable_data.gd")

var main: Node
var shots_dir := ""
var sims := 0


func _ready() -> void:
	main = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots_dir = a.substr(8)
		elif a.begins_with("--sim="):
			sims = int(a.substr(6))
	_run.call_deferred()


func _run() -> void:
	if sims > 0:
		_simulate(sims)
	if shots_dir != "":
		await _screenshots()
	print("AUTOTEST DONE")
	get_tree().quit()


# --- rules simulation --------------------------------------------------

func _simulate(n: int) -> void:
	var reached := {}
	var wins := 0
	var best_hand := 0
	var hand_use := {}
	for r in n:
		Game.new_run(1000 + r)
		var alive := true
		while alive and not Game.is_victory():
			Game.start_round()
			Game.draw_cards()
			while not Game.is_round_won() and not Game.is_round_lost():
				var pick := _best_play(Game.hand)
				var weak: bool = Game.preview(pick)["hand_id"] in ["lone", "twin", "double", "triple"]
				if weak and Game.discards_left > 0 and not Game.draw_pile.is_empty():
					var rest := Game.hand.filter(func(c): return not (c in pick))
					if not rest.is_empty():
						Game.discard_cards(rest.slice(0, mini(5, rest.size())))
						Game.draw_cards()
						continue
				var res: Dictionary = Game.play_hand(pick)
				hand_use[res["hand_id"]] = int(hand_use.get(res["hand_id"], 0)) + 1
				Game.draw_cards()
			if Game.is_round_won():
				Game.cash_out()
				_shop_bot()
			else:
				alive = false
		if Game.is_victory():
			wins += 1
		var a := mini(Game.ante, Game.MAX_ANTE + 1)
		reached[a] = int(reached.get(a, 0)) + 1
		best_hand = maxi(best_hand, int(Game.stats["best_hand"]))
	var keys := reached.keys()
	keys.sort()
	var line := ""
	for k in keys:
		line += "ante%d:%d " % [k, reached[k]]
	print("SIM runs=%d wins=%d best_hand=%d" % [n, wins, best_hand])
	print("SIM ended at: ", line)
	print("SIM formations: ", hand_use)


func _best_play(hand: Array) -> Array:
	var best: Array = []
	var best_v := -1.0
	var n := hand.size()
	var limit := 1 << n
	var need5: bool = Game.crisis.get("id", "") == "quorum"
	for mask in range(1, limit):
		var cnt := 0
		for i in n:
			if mask & (1 << i):
				cnt += 1
		if cnt > 5 or (need5 and cnt != 5):
			continue
		var cards := []
		for i in n:
			if mask & (1 << i):
				cards.append(hand[i])
		var p: Dictionary = Game.preview(cards)
		var v := float(p["chips"]) * float(p["mult"]) + cnt * 0.01
		if v > best_v:
			best_v = v
			best = cards
	if best.is_empty():
		best = hand.slice(0, mini(5, hand.size()))
	return best


func _shop_bot() -> void:
	for i in Game.shop_items.size():
		var it: Dictionary = Game.shop_items[i]
		if Game.money - int(it["cost"]) >= 2:
			Game.buy(i)
	var k := 0
	while k < Game.consumables.size():
		if Game.can_use(k, []) == "":
			Game.use_consumable(k, [])
		else:
			k += 1


# --- UI screenshots ----------------------------------------------------

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(shots_dir.path_join(name + ".png"))
	print("SHOT ", name)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _screenshots() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	main.show_title()
	await _wait(1.2)
	await _shot("01_title")

	Game.new_run(42)
	# give the run a few toys so the UI has something to show
	Game.diplomats.append({"id": "crimson_envoy", "state": {}})
	Game.diplomats.append({"id": "stargazer", "state": {}})
	Game.diplomats.append({"id": "cartographer", "state": {}})
	Game.diplomats.append({"id": "old_map", "state": {}})
	Game.consumables.append({"id": "treaty_twin"})
	Game.consumables.append({"id": "wax_seal"})
	Game.deck[3]["stamp"] = "gold"
	Game.deck[10]["stamp"] = "silver"
	main.show_blind_select()
	await _wait(1.0)
	await _shot("02_blind_select")

	main.start_round()
	await _wait(2.2)
	await _shot("03_round_hand")

	var rs: Node = main.current
	var best := _best_play(Game.hand)
	for n in rs.hand_nodes:
		if n.card in best:
			n.selected = true
	rs._layout_hand()
	rs._update_preview()
	rs._update_buttons()
	await _wait(0.6)
	await _shot("04_round_selected")
	rs._on_play()
	await _wait(1.6)
	await _shot("05_round_scoring")
	await _wait(6.0)
	await _shot("06_cash_out")

	main.show_run_info()
	await _wait(0.6)
	await _shot("07_run_info")
	main.close_modals()

	# crisis round
	Game.blind = 2
	main.start_round()
	await _wait(2.2)
	await _shot("08_crisis_round")
	var crs: Node = main.current
	if crs.hand_nodes.size() > 2:
		crs.hand_nodes[2]._on_enter()
		await _wait(0.4)
		await _shot("08b_tooltip")
		crs.hand_nodes[2]._on_exit()

	Game.blind = 0
	Game.money = 30
	Game.roll_shop()
	main.show_shop()
	await _wait(1.0)
	await _shot("09_shop")

	main.show_game_over(true)
	await _wait(1.0)
	await _shot("10_victory")
