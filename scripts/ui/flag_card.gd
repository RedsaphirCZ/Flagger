extends Control
## A playable flag card. Glides toward target_pos/target_rot every frame,
## so layout code only has to set targets.

signal clicked(node)

const UI := preload("res://scripts/ui/ui_kit.gd")
const FlagData := preload("res://scripts/data/flag_data.gd")
const FlagArt := preload("res://scripts/ui/flag_art.gd")
const FlagView := preload("res://scripts/ui/flag_view.gd")
const ConsData := preload("res://scripts/data/consumable_data.gd")

const CARD_SIZE := Vector2(100, 140)

static var _sb_body: StyleBoxFlat
static var _sb_sel: StyleBoxFlat
static var _sb_shadow: StyleBoxFlat
static var _sb_pills := {}

var card: Dictionary = {}
var flag: Dictionary = {}
var selected := false:
	set(v):
		selected = v
		queue_redraw()
		if _overlay: _overlay.queue_redraw()
var debuffed := false:
	set(v):
		debuffed = v
		if _overlay: _overlay.queue_redraw()
		if _flag_view: _flag_view.modulate = Color(0.55, 0.55, 0.6) if v else Color.WHITE
var face_up := true
var hovering := false
var interactive := true
var hold := false
var show_tooltip := true
var target_pos := Vector2.ZERO
var target_rot := 0.0
var base_scale := 1.0
var base_z := 0
var pop_amount := 0.0
var shake_amount := 0.0

var _pos := Vector2.ZERO
var _s := 1.0
var _phase := 0.0
var _flag_view: Control
var _overlay: Control


func setup(c: Dictionary) -> void:
	card = c
	flag = FlagData.get_flag(c["flag"])


func _ready() -> void:
	if _sb_body == null:
		_sb_body = UI.sb(UI.CREAM, UI.INK, 3, 8)
		_sb_sel = UI.sb(Color("fff6dc"), UI.GOLD, 4, 8)
		_sb_shadow = UI.sb(Color(0, 0, 0, 0.38), Color(0, 0, 0, 0), 0, 9)
	size = CARD_SIZE
	pivot_offset = CARD_SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	_phase = randf() * TAU
	_flag_view = FlagView.new()
	_flag_view.art = flag.get("art", [])
	_flag_view.position = Vector2(8, 24)
	_flag_view.size = Vector2(84, 56)
	_flag_view.visible = face_up
	add_child(_flag_view)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.size = CARD_SIZE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	debuffed = debuffed
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)


func snap_to(p: Vector2) -> void:
	target_pos = p
	_pos = p
	position = p


func set_face_up(v: bool) -> void:
	face_up = v
	if _flag_view:
		_flag_view.visible = v
	queue_redraw()
	if _overlay: _overlay.queue_redraw()


func refresh() -> void:
	queue_redraw()
	if _overlay: _overlay.queue_redraw()


func pop(amount: float = 0.22) -> void:
	pop_amount = amount
	var tw := create_tween()
	tw.tween_property(self, "pop_amount", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func shake() -> void:
	shake_amount = 1.0
	var tw := create_tween()
	tw.tween_property(self, "shake_amount", 0.0, 0.4)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var k := 1.0 - exp(-delta * 13.0)
	if not hold:
		_pos = _pos.lerp(target_pos, k)
	var bob := Vector2(0.0, sin(t * 1.7 + _phase) * 2.0)
	var shake_off := Vector2(sin(t * 70.0) * shake_amount * 5.0, 0.0)
	position = _pos + bob + shake_off
	var tilt := 0.0
	if hovering and interactive:
		tilt = clampf(get_local_mouse_position().x / size.x - 0.5, -0.5, 0.5) * 0.14
	rotation = lerp_angle(rotation, target_rot + tilt + sin(t * 1.3 + _phase) * 0.012, k)
	var ts := base_scale * (1.1 if hovering and interactive else 1.0)
	_s = lerpf(_s, ts, k)
	scale = Vector2.ONE * (_s + pop_amount)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if interactive:
			clicked.emit(self)
		accept_event()


func _on_enter() -> void:
	hovering = true
	z_index = 100
	queue_redraw()
	if interactive:
		Sfx.play("hover", randf_range(0.9, 1.1))
	if show_tooltip and face_up:
		var m := get_tree().current_scene
		if m and m.has_method("show_tip"):
			m.show_tip(flag["name"], tooltip_body(), get_global_rect())


func _on_exit() -> void:
	hovering = false
	z_index = base_z
	queue_redraw()
	var m := get_tree().current_scene
	if m and m.has_method("hide_tip"):
		m.hide_tip()


func tooltip_body() -> String:
	var s := "%s  ·  %s\n+%d Prestige when scored\nColours: %s" % [
		flag["cont"], flag["pat"], flag["chips"], ", ".join(PackedStringArray(flag["colors"]))]
	if String(card.get("stamp", "")) != "":
		var st: Dictionary = ConsData.STAMPS[card["stamp"]]
		s += "\n[color=#ffc94a]%s[/color]: %s" % [st["name"], st["desc"]]
	if debuffed:
		s += "\n[color=#ff4d5e]Debuffed by the Crisis[/color]"
	return s


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var lift := 5.0 if (hovering or selected) else 0.0
	draw_style_box(_sb_shadow, Rect2(Vector2(3, 5 + lift), size))
	if not face_up:
		FlagArt.draw_card_back(self, r)
		return
	draw_style_box(_sb_sel if selected else _sb_body, r)
	draw_string(UI.FONT_BOLD, Vector2(9, 19), str(flag["chips"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.PRESTIGE.darkened(0.15))
	FlagArt.draw_pattern_icon(self, Rect2(size.x - 27, 7, 18, 12), flag["pat"], UI.INK)
	draw_string(UI.FONT_BOLD, Vector2(3, 97), flag["short"], HORIZONTAL_ALIGNMENT_CENTER, size.x - 6, 13, UI.INK)
	var cols: Array = flag["colors"]
	var dx := 11.0
	var sx := size.x * 0.5 - (cols.size() - 1) * dx * 0.5
	for i in cols.size():
		var p := Vector2(sx + i * dx, 107)
		draw_circle(p, 4.5, UI.INK)
		draw_circle(p, 3.5, Color(String(FlagData.SWATCH[cols[i]])))
	var cont: String = flag["cont"]
	if not _sb_pills.has(cont):
		_sb_pills[cont] = UI.sb(Color(String(FlagData.CONT_COLORS[cont])), UI.INK, 2, 6)
	var pill := Rect2(9, 117, size.x - 18, 16)
	draw_style_box(_sb_pills[cont], pill)
	draw_string(UI.FONT_BOLD, Vector2(pill.position.x, pill.position.y + 12.5), cont.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, 11, Color.WHITE)


func _draw_overlay() -> void:
	if not face_up:
		return
	var stamp := String(card.get("stamp", ""))
	if stamp != "":
		var st: Dictionary = ConsData.STAMPS[stamp]
		var c := Vector2(size.x - 13, 29)
		_overlay.draw_circle(c, 10.0, UI.INK)
		_overlay.draw_circle(c, 8.0, Color(String(st["color"])))
		_overlay.draw_string(UI.FONT_BOLD, c + Vector2(-10, 4.5), st["letter"], HORIZONTAL_ALIGNMENT_CENTER, 20, 12, UI.INK)
	if debuffed:
		_overlay.draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color(0.08, 0.05, 0.12, 0.45))
		_overlay.draw_line(Vector2(20, 32), Vector2(size.x - 20, 92), UI.MULT, 5.0)
		_overlay.draw_line(Vector2(size.x - 20, 32), Vector2(20, 92), UI.MULT, 5.0)
