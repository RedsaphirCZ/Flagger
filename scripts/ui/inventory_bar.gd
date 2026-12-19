extends Control
## Top bar: the Diplomats you employ and the Dispatches you hold.
## Click one to reveal Sell / Use.

signal use_requested(index: int)
signal changed

const UI := preload("res://scripts/ui/ui_kit.gd")
const DipCard := preload("res://scripts/ui/dip_card.gd")
const ConsCard := preload("res://scripts/ui/cons_card.gd")
const DipData := preload("res://scripts/data/diplomat_data.gd")

var dip_panel: Panel
var cons_panel: Panel
var dip_title: Label
var cons_title: Label
var dip_nodes: Array = []
var cons_nodes: Array = []
var action_a: Button
var action_b: Button
var allow_sell := true
var _kind := ""
var _index := -1


func _ready() -> void:
	size = Vector2(970, 170)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dip_panel = UI.panel(Vector2.ZERO, Vector2(640, 170), Color(0.05, 0.06, 0.13, 0.75), UI.EDGE, 3, 12)
	add_child(dip_panel)
	dip_title = UI.place(UI.label("", 13, UI.DIM, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(14, 3), Vector2(300, 20))
	dip_panel.add_child(dip_title)
	cons_panel = UI.panel(Vector2(652, 0), Vector2(318, 170), Color(0.05, 0.06, 0.13, 0.75), UI.EDGE, 3, 12)
	add_child(cons_panel)
	cons_title = UI.place(UI.label("", 13, UI.DIM, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(14, 3), Vector2(300, 20))
	cons_panel.add_child(cons_title)
	for i in Game.max_diplomats:
		var slot := UI.panel(Vector2(18 + i * 124, 30), Vector2(86, 116), Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.08), 2, 8)
		dip_panel.add_child(slot)
	for i in Game.max_consumables:
		var slot := UI.panel(Vector2(24 + i * 92, 38), Vector2(66, 92), Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.08), 2, 8)
		cons_panel.add_child(slot)
	action_a = UI.button("Sell", UI.GOLD, Vector2(80, 30), 14)
	action_a.visible = false
	action_a.z_index = 20
	action_a.pressed.connect(_on_action_a)
	add_child(action_a)
	action_b = UI.button("Use", UI.GREEN, Vector2(80, 30), 14)
	action_b.visible = false
	action_b.z_index = 20
	action_b.pressed.connect(_on_action_b)
	add_child(action_b)
	refresh()


func refresh() -> void:
	for n in dip_nodes + cons_nodes:
		n.queue_free()
	dip_nodes.clear()
	cons_nodes.clear()
	for i in Game.diplomats.size():
		var c := DipCard.new()
		c.setup(Game.diplomats[i])
		c.position = Vector2(18 + i * 124, 30)
		c.extra_tip = "[color=#8f97c4]Click to sell ($%d)[/color]" % DipData.sell_value(Game.diplomats[i]["id"])
		c.clicked.connect(_on_dip_clicked.bind(i))
		dip_panel.add_child(c)
		dip_nodes.append(c)
	for i in Game.consumables.size():
		var c := ConsCard.new()
		c.setup(Game.consumables[i]["id"])
		c.position = Vector2(24 + i * 92, 38)
		c.extra_tip = "[color=#8f97c4]Click to use[/color]"
		c.clicked.connect(_on_cons_clicked.bind(i))
		cons_panel.add_child(c)
		cons_nodes.append(c)
	dip_title.text = "DIPLOMATS  %d/%d" % [Game.diplomats.size(), Game.max_diplomats]
	cons_title.text = "DISPATCHES  %d/%d" % [Game.consumables.size(), Game.max_consumables]
	hide_actions()


func dip_node(i: int) -> Control:
	return dip_nodes[i] if i >= 0 and i < dip_nodes.size() else null


func hide_actions() -> void:
	action_a.visible = false
	action_b.visible = false
	for n in dip_nodes + cons_nodes:
		n.selected = false
	_kind = ""
	_index = -1


func _on_dip_clicked(_node: Control, i: int) -> void:
	if _kind == "dip" and _index == i:
		hide_actions()
		return
	hide_actions()
	if not allow_sell:
		return
	_kind = "dip"
	_index = i
	dip_nodes[i].selected = true
	action_a.text = "Sell $%d" % DipData.sell_value(Game.diplomats[i]["id"])
	action_a.position = dip_panel.position + dip_nodes[i].position + Vector2(3, 122)
	action_a.position.y = minf(action_a.position.y, 140)
	action_a.visible = true


func _on_cons_clicked(_node: Control, i: int) -> void:
	if _kind == "cons" and _index == i:
		hide_actions()
		return
	hide_actions()
	_kind = "cons"
	_index = i
	cons_nodes[i].selected = true
	action_b.text = "Use"
	action_b.position = cons_panel.position + cons_nodes[i].position + Vector2(-7, 98)
	action_b.size = Vector2(80, 30)
	action_b.visible = true


func _on_action_a() -> void:
	if _kind == "dip" and _index >= 0:
		Game.sell_diplomat(_index)
		Sfx.play("coin")
		refresh()
		changed.emit()


func _on_action_b() -> void:
	if _kind == "cons" and _index >= 0:
		var i := _index
		hide_actions()
		use_requested.emit(i)
