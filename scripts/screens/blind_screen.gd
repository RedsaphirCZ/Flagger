extends Control
## Choose the next engagement: Briefing, Summit, then the ante's Crisis.

const UI := preload("res://scripts/ui/ui_kit.gd")
const Sidebar := preload("res://scripts/ui/sidebar.gd")
const InventoryBar := preload("res://scripts/ui/inventory_bar.gd")
const FlagView := preload("res://scripts/ui/flag_view.gd")

const COLORS := [Color("3aa0ff"), Color("ff9a3c"), Color("ff4d5e")]
const EMBLEMS := [
	[{"t": "hb", "c": ["3aa0ff", "f7f5ee", "3aa0ff"]}],
	[{"t": "vb", "c": ["ff9a3c", "f7f5ee", "ff9a3c"]}, {"t": "star", "p": [0.5, 0.5], "r": 0.25, "c": "ff9a3c"}],
	[{"t": "rect", "r": [0.0, 0.0, 1.0, 1.0], "c": "b3202e"}, {"t": "star", "p": [0.5, 0.5], "r": 0.33, "c": "1b1b1f"}],
]

var main: Node
var sidebar
var inv


func setup(m: Node) -> void:
	main = m


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.set_bg_theme("round")
	sidebar = Sidebar.new()
	sidebar.position = Vector2(10, 10)
	add_child(sidebar)
	sidebar.run_info_pressed.connect(func(): main.show_run_info())
	sidebar.menu_pressed.connect(func(): main.confirm("Abandon this run and return to the title?", func(): main.show_title()))
	sidebar.set_blind("Ante %d" % Game.ante, "Choose your next engagement", "Rounds this ante", "3", "", UI.ORANGE)
	sidebar.refresh_from_game()
	sidebar.set_counts(Game.base_hands, Game.base_discards)
	sidebar.footer.text = "Clear the Crisis to advance. Survive ante %d to win." % Game.MAX_ANTE

	inv = InventoryBar.new()
	inv.position = Vector2(300, 10)
	inv.allow_sell = true
	add_child(inv)
	inv.changed.connect(func(): sidebar.refresh_from_game())
	inv.use_requested.connect(_on_use)

	for b in 3:
		_build_panel(b)


func _build_panel(b: int) -> void:
	var info: Dictionary = Game.blind_info(b)
	var current := b == Game.blind
	var x := 312.0 + b * 322.0
	var col: Color = COLORS[b]
	var p := UI.panel(Vector2(x, 196), Vector2(300, 508), UI.PANEL, col if current else col.darkened(0.5), 4 if current else 2, 14)
	add_child(p)
	if not current:
		p.modulate = Color(1, 1, 1, 0.55)
	var head := UI.panel(Vector2(12, 12), Vector2(276, 54), col.darkened(0.25), Color(0, 0, 0, 0), 0, 10)
	p.add_child(head)
	var cr: Dictionary = info["crisis"]
	var title: String = cr["name"] if not cr.is_empty() else info["name"]
	head.add_child(UI.place(UI.label(title, 26, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER, 6), Vector2.ZERO, Vector2(276, 54)))
	if b == 2:
		p.add_child(UI.place(UI.label("CRISIS", 13, col, true), Vector2(0, 68), Vector2(300, 18)))

	# emblem: a waving flag on a pole
	var pole := ColorRect.new()
	pole.color = UI.CREAM
	pole.position = Vector2(96, 92)
	pole.size = Vector2(6, 120)
	pole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(pole)
	var fv := FlagView.new()
	fv.art = EMBLEMS[b]
	fv.position = Vector2(102, 96)
	fv.size = Vector2(102, 68)
	p.add_child(fv)

	p.add_child(UI.place(UI.label("Score at least", 14, UI.DIM), Vector2(0, 222), Vector2(300, 20)))
	p.add_child(UI.place(UI.label(UI.fmt(info["target"]), 34, UI.MULT, true, HORIZONTAL_ALIGNMENT_CENTER, 6), Vector2(0, 242), Vector2(300, 44)))
	p.add_child(UI.place(UI.label("Reward  " + "$".repeat(int(info["reward"])), 18, UI.GOLD, true), Vector2(0, 290), Vector2(300, 26)))
	var desc_text := "No special rules."
	if not cr.is_empty():
		desc_text = cr["desc"]
	elif b == 1:
		desc_text = "Bigger stakes, better pay."
	var desc := UI.wrapped(UI.label(desc_text, 16, UI.CREAM), Vector2(20, 326), Vector2(260, 70))
	p.add_child(desc)

	if current:
		var btn := UI.button("Begin", col.darkened(0.1), Vector2(200, 60), 24)
		btn.position = Vector2(50, 420)
		btn.pressed.connect(func(): main.start_round())
		p.add_child(btn)
	else:
		var status := "Cleared" if b < Game.blind else "Upcoming"
		p.add_child(UI.place(UI.label(status, 22, UI.DIM, true), Vector2(0, 430), Vector2(300, 40)))


func _on_use(i: int) -> void:
	var err: String = Game.can_use(i, [])
	var anchor: Vector2 = inv.cons_nodes[i].get_global_rect().get_center() + Vector2(0, 70)
	if err != "":
		main.popup_box(err, anchor, UI.STEEL, 16)
		return
	var res: Dictionary = Game.use_consumable(i, [])
	Sfx.play("buy")
	main.popup_box(res["msg"], anchor, UI.PURPLE, 18)
	inv.refresh()
	sidebar.refresh_from_game()
