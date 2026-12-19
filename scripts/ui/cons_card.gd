extends Control
## A Dispatch card: Treaties (scrolls) and Edicts (stamps).

signal clicked(node)

const UI := preload("res://scripts/ui/ui_kit.gd")
const ConsData := preload("res://scripts/data/consumable_data.gd")
const HandData := preload("res://scripts/data/hand_data.gd")

const SIZE := Vector2(66, 92)

var cons_id := ""
var def: Dictionary = {}
var hovering := false
var selected := false:
	set(v):
		selected = v
		queue_redraw()
var base_scale := 1.0
var pop_amount := 0.0
var extra_tip := ""
var _s := 1.0
var _phase := 0.0


func setup(id: String) -> void:
	cons_id = id
	def = ConsData.get_def(id)


func _ready() -> void:
	size = SIZE
	pivot_offset = SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	_phase = randf() * TAU
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)


func pop(amount: float = 0.25) -> void:
	pop_amount = amount
	var tw := create_tween()
	tw.tween_property(self, "pop_amount", 0.0, 0.3)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	_s = lerpf(_s, base_scale * (1.1 if hovering else 1.0), 1.0 - exp(-delta * 14.0))
	scale = Vector2.ONE * (_s + pop_amount)
	rotation = sin(t * 1.4 + _phase) * 0.03


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
		accept_event()


func _on_enter() -> void:
	hovering = true
	Sfx.play("hover")
	var m := get_tree().current_scene
	if m and m.has_method("show_tip"):
		var kind := "Treaty" if def["kind"] == "treaty" else "Edict"
		var body := String(def["desc"]) + "\n[color=#8f97c4]%s dispatch[/color]" % kind
		if def["kind"] == "treaty":
			body += "\n[color=#8f97c4]Currently Lv.%d[/color]" % int(Game.hand_levels.get(def["hand"], 1))
		if extra_tip != "":
			body += "\n" + extra_tip
		m.show_tip(def["name"], body, get_global_rect())


func _on_exit() -> void:
	hovering = false
	var m := get_tree().current_scene
	if m and m.has_method("hide_tip"):
		m.hide_tip()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_style_box(UI.sb(Color(0, 0, 0, 0.38), Color(0, 0, 0, 0), 0, 8), Rect2(Vector2(3, 5), size))
	var border := UI.GOLD if selected else UI.INK
	if def["kind"] == "treaty":
		draw_style_box(UI.sb(Color("e8d9b0"), border, 3, 6), r)
		draw_string(UI.FONT_BOLD, Vector2(0, 16), "TREATY", HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color("7a5a2a"))
		for i in 4:
			var y := 26.0 + i * 8.0
			draw_line(Vector2(12, y), Vector2(size.x - 12 - (10 if i == 3 else 0), y), Color("a68a5a"), 2.0)
		var c := Vector2(size.x * 0.5, 66)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 4), c + Vector2(-12, 20), c + Vector2(-4, 15), c + Vector2(0, 21), c + Vector2(2, 6)]), UI.MULT.darkened(0.2))
		draw_colored_polygon(PackedVector2Array([c + Vector2(8, 4), c + Vector2(12, 20), c + Vector2(4, 15), c + Vector2(0, 21), c + Vector2(-2, 6)]), UI.MULT.darkened(0.3))
		draw_circle(c, 10.0, Color("b8202f"))
		draw_circle(c, 7.0, Color("d43a48"))
		var initial := String(HandData.hname(def["hand"])).substr(0, 1)
		draw_string(UI.FONT_BOLD, c + Vector2(-10, 5), initial, HORIZONTAL_ALIGNMENT_CENTER, 20, 13, UI.CREAM)
	else:
		var stamp := String(def.get("stamp", ""))
		var base := Color("6b2a3a")
		if stamp != "":
			base = Color(String(ConsData.STAMPS[stamp]["color"])).darkened(0.45)
		elif def["id"] == "windfall":
			base = Color("5e4a1a")
		elif def["id"] == "exile":
			base = Color("3a3a4a")
		elif def["id"] == "annex":
			base = Color("1f5a4a")
		draw_style_box(UI.sb(base, border, 3, 6), r)
		draw_string(UI.FONT_BOLD, Vector2(0, 16), "EDICT", HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, UI.CREAM)
		var c := Vector2(size.x * 0.5, 50)
		var col := UI.CREAM
		if stamp != "":
			col = Color(String(ConsData.STAMPS[stamp]["color"]))
		# a rubber stamp
		draw_rect(Rect2(c + Vector2(-5, -20), Vector2(10, 14)), Color("2a1d18"))
		draw_circle(c + Vector2(0, -22), 7.0, Color("2a1d18"))
		draw_rect(Rect2(c + Vector2(-16, -6), Vector2(32, 8)), Color("4a3a2a"))
		draw_rect(Rect2(c + Vector2(-18, 4), Vector2(36, 18)), col)
		draw_rect(Rect2(c + Vector2(-18, 4), Vector2(36, 18)), UI.INK, false, 2.0)
		var letter := "?"
		match def["id"]:
			"windfall": letter = "$"
			"exile": letter = "X"
			"annex": letter = "+"
			_: letter = String(ConsData.STAMPS[stamp]["letter"]) if stamp != "" else "?"
		draw_string(UI.FONT_BOLD, c + Vector2(-18, 19), letter, HORIZONTAL_ALIGNMENT_CENTER, 36, 15, UI.INK)
		draw_multiline_string(UI.FONT, Vector2(2, 82), def["name"], HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, 9, 1, UI.CREAM)
