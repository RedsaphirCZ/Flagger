extends Control
## The Embassy Market between rounds.

const UI := preload("res://scripts/ui/ui_kit.gd")
const Sidebar := preload("res://scripts/ui/sidebar.gd")
const InventoryBar := preload("res://scripts/ui/inventory_bar.gd")
const DipCard := preload("res://scripts/ui/dip_card.gd")
const ConsCard := preload("res://scripts/ui/cons_card.gd")
const DipData := preload("res://scripts/data/diplomat_data.gd")
const ConsData := preload("res://scripts/data/consumable_data.gd")

const SLOT_X := [360.0, 540.0, 830.0, 990.0]
const SLOT_Y := 278.0

var main: Node
var sidebar
var inv
var offer_root: Control
var btn_next: Button
var btn_reroll: Button
var next_label: Label


func setup(m: Node) -> void:
	main = m


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.set_bg_theme("shop")
	sidebar = Sidebar.new()
	sidebar.position = Vector2(10, 10)
	add_child(sidebar)
	sidebar.run_info_pressed.connect(func(): main.show_run_info())
	sidebar.menu_pressed.connect(func(): main.confirm("Abandon this run and return to the title?", func(): main.show_title()))
	sidebar.set_blind("Embassy Market", "Hire diplomats, sign treaties and issue edicts.", "Next up", "", "", UI.GREEN)
	sidebar.footer.text = "Tip: click a diplomat in the top bar to sell it for half its price."

	inv = InventoryBar.new()
	inv.position = Vector2(300, 10)
	add_child(inv)
	inv.use_requested.connect(_on_use)
	inv.changed.connect(_refresh)

	var p := UI.panel(Vector2(300, 192), Vector2(970, 518), Color(0.05, 0.06, 0.13, 0.78), UI.GREEN.darkened(0.3), 3, 14)
	add_child(p)
	p.add_child(UI.place(UI.label("DIPLOMATS FOR HIRE", 16, UI.GREEN, true), Vector2(20, 10), Vector2(420, 24)))
	p.add_child(UI.place(UI.label("DISPATCHES", 16, UI.PURPLE, true), Vector2(480, 10), Vector2(460, 24)))
	var divider := ColorRect.new()
	divider.color = Color(1, 1, 1, 0.08)
	divider.position = Vector2(458, 20)
	divider.size = Vector2(3, 330)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(divider)

	offer_root = Control.new()
	offer_root.size = size
	offer_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(offer_root)

	btn_next = UI.button("Next Round", UI.MULT, Vector2(240, 64), 24)
	btn_next.position = Vector2(330, 620)
	btn_next.pressed.connect(func(): main.show_blind_select())
	add_child(btn_next)
	btn_reroll = UI.button("Reroll", UI.GREEN, Vector2(200, 64), 22)
	btn_reroll.position = Vector2(590, 620)
	btn_reroll.pressed.connect(_on_reroll)
	add_child(btn_reroll)
	next_label = UI.wrapped(UI.label("", 15, UI.CREAM, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(820, 600), Vector2(430, 100))
	add_child(next_label)
	_build_offers()
	_refresh()


func _refresh() -> void:
	sidebar.refresh_from_game()
	sidebar.set_counts(Game.base_hands, Game.base_discards)
	var info: Dictionary = Game.blind_info(Game.blind)
	var nm: String = Game.blind_display_name(Game.blind)
	sidebar.target_label.text = UI.fmt(info["target"])
	sidebar.reward_label.text = nm
	btn_reroll.text = "Reroll  $%d" % Game.reroll_cost
	btn_reroll.disabled = Game.money < Game.reroll_cost
	var txt := "Next: [%s]  score %s  for $%d" % [nm, UI.fmt(info["target"]), int(info["reward"])]
	var cr: Dictionary = Game.crisis_for_ante(Game.ante)
	txt += "\nThis ante's crisis: %s - %s" % [cr["name"], cr["desc"]]
	next_label.text = txt


func _build_offers() -> void:
	for c in offer_root.get_children():
		c.queue_free()
	for i in Game.shop_items.size():
		var it: Dictionary = Game.shop_items[i]
		var x: float = SLOT_X[i]
		if it["sold"]:
			offer_root.add_child(UI.place(UI.label("SOLD", 22, Color(1, 1, 1, 0.2), true), Vector2(x - 20, SLOT_Y + 30), Vector2(126, 60)))
			continue
		var node: Control
		var title := ""
		var sub := ""
		if it["kind"] == "dip":
			var dc := DipCard.new()
			dc.setup({"id": it["id"], "state": {}})
			dc.base_scale = 1.3
			node = dc
			var def := DipData.get_def(it["id"])
			title = def["name"]
			sub = DipData.RARITY_NAMES[int(def["rarity"])]
		else:
			var cc := ConsCard.new()
			cc.setup(it["id"])
			cc.base_scale = 1.3
			node = cc
			var def := ConsData.get_def(it["id"])
			title = def["name"]
			sub = "Treaty" if def["kind"] == "treaty" else "Edict"
		offer_root.add_child(node)
		var vis_w := 86.0 if it["kind"] == "dip" else 66.0
		var vis_h := 116.0 if it["kind"] == "dip" else 92.0
		node.position = Vector2(x + (86.0 - vis_w) / 2.0, SLOT_Y + (116.0 - vis_h) / 2.0)
		var price := UI.place(UI.label("$%d" % int(it["cost"]), 22, UI.GOLD, true, HORIZONTAL_ALIGNMENT_CENTER, 5), Vector2(x - 20, SLOT_Y - 48), Vector2(126, 28))
		offer_root.add_child(price)
		offer_root.add_child(UI.place(UI.label(title, 14, UI.CREAM, true), Vector2(x - 37, SLOT_Y + 152), Vector2(160, 20)))
		offer_root.add_child(UI.place(UI.label(sub, 12, UI.DIM), Vector2(x - 37, SLOT_Y + 170), Vector2(160, 16)))
		var b := UI.button("Buy", UI.GOLD.darkened(0.15), Vector2(110, 40), 17)
		b.position = Vector2(x - 12, SLOT_Y + 196)
		b.disabled = Game.money < int(it["cost"])
		b.pressed.connect(_on_buy.bind(i, b))
		offer_root.add_child(b)


func _on_buy(i: int, b: Button) -> void:
	var err: String = Game.buy(i)
	if err != "":
		main.popup_box(err, b.get_global_rect().get_center() + Vector2(0, -40), UI.STEEL, 16)
		Sfx.play("debuff", 1.3, -4.0)
		return
	Sfx.play("buy")
	main.popup_box("Hired!" if Game.shop_items[i]["kind"] == "dip" else "Acquired!", b.get_global_rect().get_center() + Vector2(0, -60), UI.GREEN, 18)
	inv.refresh()
	_build_offers()
	_refresh()


func _on_reroll() -> void:
	if Game.reroll_shop():
		Sfx.play("coin")
		_build_offers()
		_refresh()


func _on_use(i: int) -> void:
	var err: String = Game.can_use(i, [])
	var anchor: Vector2 = inv.cons_nodes[i].get_global_rect().get_center() + Vector2(0, 70)
	if err != "":
		main.popup_box(err, anchor, UI.STEEL, 16)
		Sfx.play("debuff", 1.3, -4.0)
		return
	var res: Dictionary = Game.use_consumable(i, [])
	Sfx.play("buy")
	main.popup_box(res["msg"], anchor, UI.PURPLE, 18)
	inv.refresh()
	_build_offers()
	_refresh()
