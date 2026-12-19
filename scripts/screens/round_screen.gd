extends Control
## One round: draw flags, raise formations, watch the score cascade.

const UI := preload("res://scripts/ui/ui_kit.gd")
const FlagData := preload("res://scripts/data/flag_data.gd")
const HandData := preload("res://scripts/data/hand_data.gd")
const Sidebar := preload("res://scripts/ui/sidebar.gd")
const InventoryBar := preload("res://scripts/ui/inventory_bar.gd")
const FlagCard := preload("res://scripts/ui/flag_card.gd")
const FlagArt := preload("res://scripts/ui/flag_art.gd")

const HAND_Y := 470.0
const PLAY_Y := 250.0
const CENTER_X := 785.0
const DECK_POS := Vector2(1196, 640)

var main: Node
var sidebar
var inv
var cards_layer: Control
var hand_nodes: Array = []
var played_nodes: Array = []
var busy := true
var sort_mode := "pattern"
var btn_play: Button
var btn_discard: Button
var btn_sort_pat: Button
var btn_sort_cont: Button
var deck_pile: Control
var deck_label: Label
var hint_label: Label
var overlay: Control


func setup(m: Node) -> void:
	main = m


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Game.start_round()
	_build()
	_refresh_sidebar()
	main.set_bg_theme("crisis" if not Game.crisis.is_empty() else "round")
	await get_tree().create_timer(0.3).timeout
	await _deal()
	busy = false
	_update_buttons()


# --- construction ------------------------------------------------------

func _build() -> void:
	sidebar = Sidebar.new()
	sidebar.position = Vector2(10, 10)
	add_child(sidebar)
	sidebar.run_info_pressed.connect(func(): main.show_run_info())
	sidebar.menu_pressed.connect(_on_menu)

	inv = InventoryBar.new()
	inv.position = Vector2(300, 10)
	add_child(inv)
	inv.use_requested.connect(_on_use)
	inv.changed.connect(_refresh_sidebar)

	var play_area := UI.panel(Vector2(300, 192), Vector2(970, 226), Color(0, 0, 0, 0.18), Color(1, 1, 1, 0.07), 2, 14)
	add_child(play_area)
	hint_label = UI.place(UI.label("Select up to 5 flags, then raise them", 16, Color(1, 1, 1, 0.28)), Vector2(0, 0), Vector2(970, 226))
	play_area.add_child(hint_label)

	btn_play = UI.button("Raise Flags", UI.GREEN, Vector2(180, 54), 21)
	btn_play.position = Vector2(474, 652)
	btn_play.pressed.connect(_on_play)
	add_child(btn_play)
	btn_sort_pat = UI.button("Pattern", UI.ORANGE, Vector2(110, 54), 17)
	btn_sort_pat.position = Vector2(668, 652)
	btn_sort_pat.pressed.connect(func(): _set_sort("pattern"))
	add_child(btn_sort_pat)
	btn_sort_cont = UI.button("Continent", UI.ORANGE, Vector2(110, 54), 17)
	btn_sort_cont.position = Vector2(792, 652)
	btn_sort_cont.pressed.connect(func(): _set_sort("continent"))
	add_child(btn_sort_cont)
	btn_discard = UI.button("Retire", UI.MULT, Vector2(180, 54), 21)
	btn_discard.position = Vector2(916, 652)
	btn_discard.pressed.connect(_on_discard)
	add_child(btn_discard)

	deck_pile = Control.new()
	deck_pile.position = DECK_POS
	deck_pile.size = Vector2(50, 68)
	deck_pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deck_pile.draw.connect(_draw_pile)
	add_child(deck_pile)
	deck_label = UI.place(UI.label("", 14, UI.CREAM, true, HORIZONTAL_ALIGNMENT_RIGHT, 4), DECK_POS + Vector2(-92, 40), Vector2(84, 22))
	add_child(deck_label)

	cards_layer = Control.new()
	cards_layer.size = size
	cards_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cards_layer)


func _draw_pile() -> void:
	var n := mini(4, int(ceil(Game.draw_pile.size() / 8.0)))
	for i in n:
		FlagArt.draw_card_back(deck_pile, Rect2(Vector2(-i * 2.0, -i * 3.0), deck_pile.size))
	if n == 0:
		deck_pile.draw_rect(Rect2(Vector2.ZERO, deck_pile.size), Color(1, 1, 1, 0.15), false, 2.0)


func _refresh_sidebar() -> void:
	var info: Dictionary = Game.blind_info(Game.blind)
	var cr: Dictionary = info["crisis"]
	var colors := [UI.PRESTIGE, UI.ORANGE, UI.MULT]
	var title: String = cr["name"] if not cr.is_empty() else info["name"]
	var desc: String = cr["desc"] if not cr.is_empty() else ("A routine diplomatic briefing" if Game.blind == 0 else "Heads of state are watching")
	sidebar.set_blind(title, desc, "Score at least", UI.fmt(info["target"]), "Reward: " + "$".repeat(int(info["reward"])), colors[Game.blind])
	sidebar.set_score(Game.round_score)
	sidebar.refresh_from_game()
	sidebar.footer.text = "Flags left in deck: %d/%d" % [Game.draw_pile.size(), Game.deck.size()]


# --- hand management ---------------------------------------------------

func _deal() -> void:
	var drawn: Array = Game.draw_cards()
	var new_nodes := []
	for c in drawn:
		var node := FlagCard.new()
		node.setup(c)
		node.debuffed = Game.is_debuffed(c)
		node.hold = true
		cards_layer.add_child(node)
		node.snap_to(DECK_POS + Vector2(-21, -30))
		node.clicked.connect(_on_card_clicked)
		hand_nodes.append(node)
		new_nodes.append(node)
	_sort_hand()
	_layout_hand()
	for node in hand_nodes:
		if node in new_nodes:
			node.hold = false
			Sfx.play("card", randf_range(0.85, 1.15))
			await _wait(0.06)
	deck_pile.queue_redraw()
	_update_buttons()
	_refresh_sidebar()


func _sort_key(n) -> int:
	var f: Dictionary = n.flag
	var pi := FlagData.PATTERNS.find(f["pat"])
	var ci := FlagData.CONTINENTS.find(f["cont"])
	var ch := 100 - int(f["chips"])
	if sort_mode == "pattern":
		return pi * 100000 + ch * 100 + ci
	return ci * 100000 + pi * 1000 + ch


func _sort_hand() -> void:
	hand_nodes.sort_custom(func(a, b): return _sort_key(a) < _sort_key(b))


func _set_sort(mode: String) -> void:
	sort_mode = mode
	_sort_hand()
	_layout_hand()


func _layout_hand() -> void:
	var n := hand_nodes.size()
	var spacing := minf(108.0, 860.0 / maxf(1.0, n))
	for i in n:
		var node = hand_nodes[i]
		var off := i - (n - 1) / 2.0
		var y := HAND_Y + absf(off) * absf(off) * 1.6 - (34.0 if node.selected else 0.0)
		node.target_pos = Vector2(CENTER_X + off * spacing - node.size.x / 2.0, y)
		node.target_rot = off * 0.035
		node.base_z = i
		if not node.hovering:
			node.z_index = i


func _layout_played() -> void:
	var n := played_nodes.size()
	for i in n:
		var node = played_nodes[i]
		var off := i - (n - 1) / 2.0
		node.target_pos = Vector2(CENTER_X + off * 112.0 - node.size.x / 2.0, PLAY_Y)
		node.target_rot = 0.0
		node.base_z = 10 + i
		node.z_index = 10 + i


func _selected_nodes() -> Array:
	return hand_nodes.filter(func(n): return n.selected)


func _selected_cards() -> Array:
	return _selected_nodes().map(func(n): return n.card)


func _on_card_clicked(node) -> void:
	if busy:
		return
	if node.selected:
		node.selected = false
		Sfx.play("deselect")
	else:
		if _selected_nodes().size() >= 5:
			node.shake()
			Sfx.play("debuff", 1.5, -6.0)
			return
		node.selected = true
		Sfx.play("select", randf_range(0.95, 1.08))
	_layout_hand()
	_update_preview()
	_update_buttons()


func _update_preview() -> void:
	var cards := _selected_cards()
	if cards.is_empty():
		sidebar.clear_hand()
		return
	var p: Dictionary = Game.preview(cards)
	sidebar.set_hand(p["name"], p["lvl"], p["chips"], p["mult"])


func _update_buttons() -> void:
	var cards := _selected_cards()
	btn_play.disabled = busy or Game.play_error(cards) != ""
	btn_discard.disabled = busy or cards.is_empty() or Game.discards_left <= 0
	btn_sort_pat.disabled = busy
	btn_sort_cont.disabled = busy
	sidebar.menu_btn.disabled = busy
	deck_label.text = "%d/%d" % [Game.draw_pile.size(), Game.deck.size()]
	hint_label.visible = played_nodes.is_empty()
	if Game.crisis.get("id", "") == "quorum":
		hint_label.text = "Quorum: you must raise exactly 5 flags"


# --- raising (playing) a hand -----------------------------------------

func _on_play() -> void:
	if busy:
		return
	var sel := _selected_nodes()
	var cards := sel.map(func(n): return n.card)
	if Game.play_error(cards) != "":
		return
	busy = true
	main.hide_tip()
	for n in sel:
		hand_nodes.erase(n)
		n.selected = false
		n.interactive = false
	played_nodes = sel
	_layout_played()
	_layout_hand()
	_update_buttons()
	Sfx.play("card")
	var res: Dictionary = Game.play_hand(cards)
	sidebar.set_counts(Game.hands_left, Game.discards_left)
	sidebar.set_hand(HandData.hname(res["hand_id"]), res["lvl"], res["base_chips"], res["base_mult"])
	UI.pulse(sidebar.hand_name, 0.3)
	await _wait(0.45)
	for i in res["scoring"]:
		var pn = played_nodes[i]
		pn.target_pos = pn.target_pos + Vector2(0, -22)
	await _wait(0.25)

	var step := 0
	var pitch := 1.0
	var chips_shown := float(res["base_chips"])
	var mult_shown := float(res["base_mult"])
	for e in res["events"]:
		var delay := maxf(0.13, 0.34 - step * 0.012)
		step += 1
		var kind: String = e["kind"]
		var anchor := _event_anchor(e)
		var dn = inv.dip_node(e["dip"])
		if dn:
			dn.pop()
		match e["t"]:
			"card":
				played_nodes[e["card"]].pop()
			"debuff":
				played_nodes[e["card"]].shake()
		match kind:
			"chips":
				main.popup_box(e["text"], anchor, UI.PRESTIGE)
				Sfx.play("chips", pitch)
				pitch = minf(pitch + 0.04, 2.2)
			"mult":
				main.popup_box(e["text"], anchor, UI.MULT)
				Sfx.play("mult", pitch)
			"xmult":
				main.popup_box(e["text"], anchor, UI.MULT.darkened(0.2), 26)
				Sfx.play("xmult")
				main.shake_screen(4.0)
			"money":
				main.popup_box(e["text"], anchor, UI.GOLD.darkened(0.15))
				Sfx.play("coin")
			_:
				main.popup_box(e["text"], anchor, UI.STEEL, 18)
				Sfx.play("debuff" if e["t"] == "debuff" else "note")
		if float(e["chips"]) != chips_shown:
			chips_shown = float(e["chips"])
			sidebar.set_chips(chips_shown)
		if float(e["mult"]) != mult_shown:
			mult_shown = float(e["mult"])
			sidebar.set_mult(mult_shown)
		if kind == "money" or e["t"] == "crisis":
			sidebar.set_money(Game.money)
		await _wait(delay)

	await _wait(0.25)
	var total: int = res["total"]
	Sfx.play("score")
	main.popup_box(UI.fmt(total), Vector2(CENTER_X, PLAY_Y - 30), UI.PANEL_2, 40, 1.2)
	if float(total) >= Game.target * 0.5:
		main.shake_screen(6.0)
	await sidebar.animate_score(Game.round_score - total, Game.round_score)
	sidebar.set_money(Game.money)
	await _wait(0.35)
	for n in played_nodes:
		n.target_pos = Vector2(1400, n.target_pos.y - 60)
		n.target_rot = 0.6
		var tw: Tween = n.create_tween()
		tw.tween_interval(0.6)
		tw.tween_callback(n.queue_free)
	played_nodes = []
	sidebar.clear_hand()
	inv.refresh()
	await _wait(0.3)
	if Game.is_round_won():
		_round_won()
		return
	await _deal()
	if Game.is_round_lost():
		_round_lost()
		return
	busy = false
	_update_buttons()


func _event_anchor(e: Dictionary) -> Vector2:
	if int(e["card"]) >= 0 and int(e["card"]) < played_nodes.size():
		var n = played_nodes[e["card"]]
		return n.get_global_rect().get_center() + Vector2(0, -88)
	var dn = inv.dip_node(e["dip"])
	if dn:
		return dn.get_global_rect().get_center() + Vector2(0, 72)
	return sidebar.blind_panel.get_global_rect().get_center()


# --- retiring (discarding) ---------------------------------------------

func _on_discard() -> void:
	if busy or Game.discards_left <= 0:
		return
	var sel := _selected_nodes()
	if sel.is_empty():
		return
	busy = true
	main.hide_tip()
	var cards := sel.map(func(n): return n.card)
	Game.discard_cards(cards)
	for n in sel:
		hand_nodes.erase(n)
		n.interactive = false
		n.target_pos = Vector2(1400, n.target_pos.y + 40)
		n.target_rot = 0.8
		var tw: Tween = n.create_tween()
		tw.tween_interval(0.6)
		tw.tween_callback(n.queue_free)
		Sfx.play("card", randf_range(0.7, 0.9))
	sidebar.set_counts(Game.hands_left, Game.discards_left)
	sidebar.clear_hand()
	_layout_hand()
	await _wait(0.3)
	await _deal()
	if Game.is_round_lost():
		_round_lost()
		return
	busy = false
	_update_buttons()


# --- dispatches --------------------------------------------------------

func _on_use(i: int) -> void:
	if busy:
		return
	var cards := _selected_cards()
	var err: String = Game.can_use(i, cards)
	var anchor: Vector2 = inv.cons_nodes[i].get_global_rect().get_center() + Vector2(0, 70)
	if err != "":
		main.popup_box(err, anchor, UI.STEEL, 16)
		Sfx.play("debuff", 1.3, -4.0)
		return
	var res: Dictionary = Game.use_consumable(i, cards)
	Sfx.play("buy")
	main.popup_box(res["msg"], anchor, UI.PURPLE, 18)
	for c in res["stamped"]:
		var n = _node_for(c)
		if n:
			n.refresh()
			n.pop(0.3)
	for c in res["removed"]:
		var n = _node_for(c)
		if n:
			hand_nodes.erase(n)
			n.interactive = false
			n.target_pos = Vector2(n.target_pos.x, 800)
			var tw: Tween = n.create_tween()
			tw.tween_property(n, "modulate:a", 0.0, 0.4)
			tw.tween_callback(n.queue_free)
	for c in res["added"]:
		var node := FlagCard.new()
		node.setup(c)
		node.debuffed = Game.is_debuffed(c)
		cards_layer.add_child(node)
		node.snap_to(DECK_POS + Vector2(-21, -30))
		node.clicked.connect(_on_card_clicked)
		hand_nodes.append(node)
	for n in hand_nodes:
		n.selected = false
	_sort_hand()
	_layout_hand()
	inv.refresh()
	_refresh_sidebar()
	_update_preview()
	_update_buttons()


func _node_for(card: Dictionary):
	for n in hand_nodes:
		if n.card == card:
			return n
	return null


# --- end of round ------------------------------------------------------

func _round_won() -> void:
	Sfx.play("win")
	main.shake_screen(5.0)
	for n in hand_nodes:
		n.interactive = false
		n.target_pos = DECK_POS + Vector2(-21, -30)
		n.target_rot = 0.0
		var tw: Tween = n.create_tween()
		tw.tween_interval(0.45)
		tw.tween_callback(n.queue_free)
	hand_nodes.clear()
	await _wait(0.5)
	_show_cash_out()


func _show_cash_out() -> void:
	var lines: Array = Game.cash_out_breakdown()
	overlay = Control.new()
	overlay.size = size
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.size = size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	var h := 190.0 + lines.size() * 40.0
	var p := UI.panel(Vector2(CENTER_X - 260, 360 - h / 2.0), Vector2(520, h), UI.PANEL, UI.GOLD, 4, 14)
	overlay.add_child(p)
	p.pivot_offset = p.size / 2.0
	p.scale = Vector2(0.6, 0.6)
	p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	p.add_child(UI.place(UI.label("ROUND CLEARED", 34, UI.GREEN, true, HORIZONTAL_ALIGNMENT_CENTER, 8), Vector2(0, 14), Vector2(520, 44)))
	p.add_child(UI.place(UI.label("Scored %s of %s" % [UI.fmt(Game.round_score), UI.fmt(Game.target)], 16, UI.DIM), Vector2(0, 56), Vector2(520, 22)))
	var total := 0
	for k in lines.size():
		var l: Dictionary = lines[k]
		total += int(l["amount"])
		var y := 92.0 + k * 40.0
		var row := Control.new()
		row.position = Vector2(30, y)
		row.size = Vector2(460, 34)
		row.modulate.a = 0.0
		p.add_child(row)
		row.add_child(UI.place(UI.label(l["label"], 19, UI.TEXT, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2.ZERO, Vector2(340, 34)))
		row.add_child(UI.place(UI.label("+$%d" % int(l["amount"]), 22, UI.GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT, 4), Vector2(340, 0), Vector2(120, 34)))
		var tw := row.create_tween()
		tw.tween_interval(0.25 + k * 0.22)
		tw.tween_callback(func(): Sfx.play("coin", 1.0 + k * 0.08))
		tw.tween_property(row, "modulate:a", 1.0, 0.15)
	var btn := UI.button("Cash Out  $%d" % total, UI.GOLD.darkened(0.1), Vector2(280, 60), 24)
	btn.position = Vector2(120, h - 78)
	btn.pressed.connect(_on_cash_out)
	p.add_child(btn)


func _on_cash_out() -> void:
	Game.cash_out()
	if Game.is_victory():
		main.show_game_over(true)
	else:
		main.show_shop()


func _round_lost() -> void:
	busy = true
	Sfx.play("lose")
	main.shake_screen(8.0)
	await _wait(0.9)
	main.show_game_over(false)


func _on_menu() -> void:
	if busy:
		return
	main.confirm("Abandon this run and return to the title?", func(): main.show_title())


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout
