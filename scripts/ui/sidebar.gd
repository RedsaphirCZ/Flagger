extends Control
## Left-hand status column: blind, score, current formation, counters.

signal run_info_pressed
signal menu_pressed

const UI := preload("res://scripts/ui/ui_kit.gd")

var blind_panel: Panel
var blind_title: Label
var blind_desc: Label
var target_caption: Label
var target_label: Label
var reward_label: Label
var score_label: Label
var hand_name: Label
var hand_lvl: Label
var chips_label: Label
var mult_label: Label
var chips_panel: Panel
var mult_panel: Panel
var hands_label: Label
var discards_label: Label
var money_label: Label
var ante_label: Label
var round_label: Label
var info_btn: Button
var menu_btn: Button
var footer: Label


func _ready() -> void:
	size = Vector2(280, 700)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.panel(Vector2.ZERO, size, Color(0.05, 0.06, 0.13, 0.82), UI.EDGE, 3, 14))

	blind_panel = UI.panel(Vector2(10, 10), Vector2(260, 152), UI.PANEL_2, UI.PRESTIGE, 3, 10)
	add_child(blind_panel)
	blind_title = UI.place(UI.label("", 26, UI.TEXT, true, HORIZONTAL_ALIGNMENT_CENTER, 6), Vector2(0, 6), Vector2(260, 32))
	blind_panel.add_child(blind_title)
	blind_desc = UI.wrapped(UI.label("", 13, UI.CREAM), Vector2(10, 38), Vector2(240, 36))
	blind_panel.add_child(blind_desc)
	target_caption = UI.place(UI.label("Score at least", 13, UI.DIM), Vector2(0, 76), Vector2(260, 16))
	blind_panel.add_child(target_caption)
	target_label = UI.place(UI.label("", 30, UI.MULT, true, HORIZONTAL_ALIGNMENT_CENTER, 6), Vector2(0, 92), Vector2(260, 34))
	blind_panel.add_child(target_label)
	reward_label = UI.place(UI.label("", 15, UI.GOLD, true), Vector2(0, 126), Vector2(260, 20))
	blind_panel.add_child(reward_label)

	var sp := UI.panel(Vector2(10, 170), Vector2(260, 58), UI.PANEL, UI.EDGE, 2, 10)
	add_child(sp)
	sp.add_child(UI.place(UI.label("Round\nscore", 14, UI.DIM, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(14, 0), Vector2(80, 58)))
	score_label = UI.place(UI.label("0", 30, UI.TEXT, true, HORIZONTAL_ALIGNMENT_RIGHT, 6), Vector2(80, 0), Vector2(166, 58))
	sp.add_child(score_label)

	var hp := UI.panel(Vector2(10, 236), Vector2(260, 112), UI.PANEL, UI.EDGE, 2, 10)
	add_child(hp)
	hand_name = UI.place(UI.label("", 21, UI.TEXT, true, HORIZONTAL_ALIGNMENT_CENTER, 5), Vector2(0, 4), Vector2(260, 28))
	hp.add_child(hand_name)
	hand_lvl = UI.place(UI.label("", 13, UI.DIM), Vector2(0, 30), Vector2(260, 18))
	hp.add_child(hand_lvl)
	chips_panel = UI.panel(Vector2(12, 54), Vector2(104, 48), UI.PRESTIGE.darkened(0.1), UI.INK, 2, 8)
	hp.add_child(chips_panel)
	chips_label = UI.place(UI.label("0", 26, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER, 5), Vector2.ZERO, Vector2(104, 48))
	chips_panel.add_child(chips_label)
	hp.add_child(UI.place(UI.label("×", 28, UI.MULT, true), Vector2(116, 54), Vector2(28, 48)))
	mult_panel = UI.panel(Vector2(144, 54), Vector2(104, 48), UI.MULT.darkened(0.1), UI.INK, 2, 8)
	hp.add_child(mult_panel)
	mult_label = UI.place(UI.label("0", 26, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER, 5), Vector2.ZERO, Vector2(104, 48))
	mult_panel.add_child(mult_label)

	hands_label = _counter(Vector2(10, 356), "Hands", UI.PRESTIGE)
	discards_label = _counter(Vector2(144, 356), "Retires", UI.MULT)

	var mp := UI.panel(Vector2(10, 430), Vector2(260, 58), UI.PANEL, UI.EDGE, 2, 10)
	add_child(mp)
	money_label = UI.place(UI.label("$0", 34, UI.GOLD, true, HORIZONTAL_ALIGNMENT_CENTER, 6), Vector2.ZERO, Vector2(260, 58))
	mp.add_child(money_label)

	ante_label = _counter(Vector2(10, 496), "Ante", UI.ORANGE)
	round_label = _counter(Vector2(144, 496), "Round", UI.ORANGE)

	info_btn = UI.button("Run Info", UI.PURPLE, Vector2(126, 46), 17)
	info_btn.position = Vector2(10, 578)
	info_btn.pressed.connect(func(): run_info_pressed.emit())
	add_child(info_btn)
	menu_btn = UI.button("Menu", UI.STEEL, Vector2(126, 46), 17)
	menu_btn.position = Vector2(144, 578)
	menu_btn.pressed.connect(func(): menu_pressed.emit())
	add_child(menu_btn)

	footer = UI.wrapped(UI.label("", 12, UI.DIM), Vector2(14, 632), Vector2(252, 60))
	add_child(footer)
	clear_hand()


func _counter(pos: Vector2, caption: String, color: Color) -> Label:
	var p := UI.panel(pos, Vector2(126, 66), UI.PANEL, UI.EDGE, 2, 10)
	add_child(p)
	p.add_child(UI.place(UI.label(caption, 13, UI.DIM), Vector2(0, 4), Vector2(126, 18)))
	var l: Label = UI.place(UI.label("0", 28, color, true, HORIZONTAL_ALIGNMENT_CENTER, 5), Vector2(0, 22), Vector2(126, 40))
	p.add_child(l)
	return l


func set_blind(title: String, desc: String, caption: String, target_text: String, reward_text: String, color: Color) -> void:
	blind_title.text = title
	blind_desc.text = desc
	target_caption.text = caption
	target_label.text = target_text
	reward_label.text = reward_text
	blind_panel.add_theme_stylebox_override("panel", UI.sb(color.darkened(0.55), color, 3, 10, 4))


func set_score(v: int) -> void:
	score_label.text = UI.fmt(v)


func animate_score(from: int, to: int) -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float): score_label.text = UI.fmt(int(v)), float(from), float(to), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	UI.pulse(score_label, 0.3)


func set_hand(hname: String, lvl: int, chips: float, mult: float) -> void:
	hand_name.text = hname
	hand_lvl.text = "level %d" % lvl if lvl > 0 else ""
	chips_label.text = UI.fmt(chips)
	mult_label.text = UI.fmt_mult(mult)


func clear_hand() -> void:
	hand_name.text = "-"
	hand_lvl.text = "select flags to preview"
	chips_label.text = "0"
	mult_label.text = "0"


func set_chips(v: float) -> void:
	chips_label.text = UI.fmt(v)
	UI.pulse(chips_panel, 0.18)


func set_mult(v: float) -> void:
	mult_label.text = UI.fmt_mult(v)
	UI.pulse(mult_panel, 0.18)


func set_counts(h: int, d: int) -> void:
	hands_label.text = str(h)
	discards_label.text = str(d)


func set_money(m: int) -> void:
	if money_label.text != "$%d" % m:
		money_label.text = "$%d" % m
		UI.pulse(money_label, 0.15)


func set_ante(a: int, round_no: int, max_ante: int) -> void:
	ante_label.text = "%d/%d" % [mini(a, max_ante), max_ante]
	round_label.text = str(round_no)


func refresh_from_game() -> void:
	set_money(Game.money)
	set_counts(Game.hands_left, Game.discards_left)
	set_ante(Game.ante, Game.round_number(), Game.MAX_ANTE)
