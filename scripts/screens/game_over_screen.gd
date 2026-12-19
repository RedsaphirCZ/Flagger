extends Control
## End of a run, won or lost.

const UI := preload("res://scripts/ui/ui_kit.gd")
const FlagView := preload("res://scripts/ui/flag_view.gd")

var main: Node
var won := false


func setup(m: Node, did_win: bool) -> void:
	main = m
	won = did_win


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.set_bg_theme("victory" if won else "defeat")
	var col := UI.GOLD if won else UI.MULT
	var p := UI.panel(Vector2(340, 90), Vector2(600, 540), UI.PANEL, col, 4, 16)
	add_child(p)
	p.pivot_offset = p.size / 2.0
	p.scale = Vector2(0.7, 0.7)
	p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var fv := FlagView.new()
	fv.art = [{"t": "hb", "c": ["ffc94a", "f7f5ee", "ffc94a"]}, {"t": "star", "p": [0.5, 0.5], "r": 0.3, "c": "3ccf7a"}] if won \
		else [{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "f7f5ee"}]
	fv.position = Vector2(255, 24)
	fv.size = Vector2(90, 60)
	p.add_child(fv)

	var title := "WORLD ORDER ESTABLISHED" if won else "DIPLOMATIC COLLAPSE"
	p.add_child(UI.place(UI.label(title, 34, col, true, HORIZONTAL_ALIGNMENT_CENTER, 8), Vector2(0, 96), Vector2(600, 46)))
	var sub := "Every crisis defused. The world salutes your flags." if won else "Your coalition crumbled during %s." % Game.blind_display_name(Game.blind)
	p.add_child(UI.place(UI.label(sub, 16, UI.CREAM), Vector2(0, 142), Vector2(600, 24)))

	var rows := [
		["Ante reached", "%d / %d" % [mini(Game.ante, Game.MAX_ANTE), Game.MAX_ANTE]],
		["Rounds cleared", str(Game.stats.get("rounds_won", 0))],
		["Best single hand", UI.fmt(Game.stats.get("best_hand", 0))],
		["Most raised formation", Game.most_played_hand()],
		["Diplomats employed", str(Game.diplomats.size())],
		["Money", "$%d" % Game.money],
	]
	for i in rows.size():
		var y := 190.0 + i * 42.0
		var bg := UI.panel(Vector2(50, y), Vector2(500, 36), UI.PANEL_2, Color(0, 0, 0, 0), 0, 8)
		p.add_child(bg)
		bg.add_child(UI.place(UI.label(rows[i][0], 18, UI.DIM, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(16, 0), Vector2(260, 36)))
		bg.add_child(UI.place(UI.label(rows[i][1], 20, UI.TEXT, true, HORIZONTAL_ALIGNMENT_RIGHT, 4), Vector2(240, 0), Vector2(244, 36)))

	var again := UI.button("New Run", UI.GREEN, Vector2(220, 60), 24)
	again.position = Vector2(70, 456)
	again.pressed.connect(func(): main.new_run())
	p.add_child(again)
	var menu := UI.button("Title", UI.STEEL, Vector2(220, 60), 24)
	menu.position = Vector2(310, 456)
	menu.pressed.connect(func(): main.show_title())
	p.add_child(menu)
	Game.run_active = false
