extends Control
## A Diplomat card: a procedurally drawn portrait plus name.

signal clicked(node)

const UI := preload("res://scripts/ui/ui_kit.gd")
const DipData := preload("res://scripts/data/diplomat_data.gd")
const FlagArt := preload("res://scripts/ui/flag_art.gd")

const SIZE := Vector2(86, 116)
const SKINS := ["f1c9a5", "d9a27a", "a8714f", "6e4630"]

var inst: Dictionary = {}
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


func setup(i: Dictionary) -> void:
	inst = i
	def = DipData.get_def(i["id"])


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
	tw.tween_property(self, "pop_amount", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	_s = lerpf(_s, base_scale * (1.08 if hovering else 1.0), 1.0 - exp(-delta * 14.0))
	scale = Vector2.ONE * (_s + pop_amount)
	rotation = sin(t * 1.2 + _phase) * 0.025


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
		accept_event()


func _on_enter() -> void:
	hovering = true
	Sfx.play("hover")
	var m := get_tree().current_scene
	if m and m.has_method("show_tip"):
		var rarity := int(def["rarity"])
		var body := DipData.describe(inst)
		body += "\n[color=#%s]%s Diplomat[/color]" % [DipData.RARITY_COLORS[rarity], DipData.RARITY_NAMES[rarity]]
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
	var rc := Color(String(DipData.RARITY_COLORS[int(def["rarity"])]))
	draw_style_box(UI.sb(Color(0, 0, 0, 0.38), Color(0, 0, 0, 0), 0, 9), Rect2(Vector2(3, 6), size))
	draw_style_box(UI.sb(Color("1d2347"), UI.GOLD if selected else rc, 4 if selected else 3, 8), r)
	var art: Dictionary = def["art"]
	var pr := Rect2(7, 7, 72, 66)
	draw_rect(pr, Color(String(art["bg"])))
	# light rays
	var c := pr.get_center() + Vector2(0, -6)
	for i in 6:
		var a := i * TAU / 6.0 + 0.3
		var p1 := c + Vector2(cos(a), sin(a)) * 60
		var p2 := c + Vector2(cos(a + 0.35), sin(a + 0.35)) * 60
		FlagArt._draw_clipped(self, PackedVector2Array([c, p1, p2]), PackedVector2Array([pr.position, Vector2(pr.end.x, pr.position.y), pr.end, Vector2(pr.position.x, pr.end.y)]), Color(1, 1, 1, 0.07))
	# bust
	var o := pr.position
	var suit := Color("1c1c28")
	draw_colored_polygon(PackedVector2Array([o + Vector2(8, 66), o + Vector2(12, 50), o + Vector2(24, 44), o + Vector2(48, 44), o + Vector2(60, 50), o + Vector2(64, 66)]), suit)
	draw_colored_polygon(PackedVector2Array([o + Vector2(30, 44), o + Vector2(36, 56), o + Vector2(42, 44)]), UI.CREAM)
	FlagArt._draw_clipped(self, PackedVector2Array([o + Vector2(18, 44), o + Vector2(26, 44), o + Vector2(58, 66), o + Vector2(48, 66)]),
		PackedVector2Array([o + Vector2(8, 66), o + Vector2(12, 50), o + Vector2(24, 44), o + Vector2(48, 44), o + Vector2(60, 50), o + Vector2(64, 66)]),
		Color(String(art["sash"])))
	var skin := Color(String(SKINS[int(art.get("skin", 0)) % SKINS.size()]))
	draw_rect(Rect2(o + Vector2(32, 34), Vector2(8, 11)), skin.darkened(0.1))
	draw_circle(o + Vector2(36, 27), 12.0, skin)
	draw_arc(o + Vector2(36, 26), 12.0, PI * 1.05, PI * 1.95, 12, Color("2a1d18"), 6.0)
	draw_circle(o + Vector2(31, 28), 1.6, UI.INK)
	draw_circle(o + Vector2(41, 28), 1.6, UI.INK)
	# icon badge
	var bc := o + Vector2(12, 12)
	draw_circle(bc, 10.0, UI.INK)
	draw_circle(bc, 8.5, Color("f2e8cf"))
	_draw_icon(String(art["icon"]), Rect2(bc - Vector2(6, 5), Vector2(12, 10)))
	draw_rect(pr, UI.INK, false, 2.0)
	var nm: String = def["name"]
	var fs := 11
	var longest := ""
	for word in nm.split(" "):
		if word.length() > longest.length():
			longest = word
	while fs > 8 and UI.FONT_BOLD.get_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 8:
		fs -= 1
	draw_multiline_string(UI.FONT_BOLD, Vector2(3, 87), nm, HORIZONTAL_ALIGNMENT_CENTER, size.x - 6, fs, 2, UI.CREAM)


func _draw_icon(icon: String, r: Rect2) -> void:
	var c := r.get_center()
	match icon:
		"pin":
			draw_circle(c, 4.5, UI.MULT)
			draw_circle(c, 2.0, UI.GOLD)
		"coin":
			draw_circle(c, 5.0, UI.GOLD.darkened(0.2))
			draw_circle(c, 3.5, UI.GOLD)
		"globe":
			draw_circle(c, 5.0, UI.PRESTIGE)
			draw_arc(c, 5.0, 0, TAU, 16, UI.INK, 1.0)
			draw_line(c + Vector2(-5, 0), c + Vector2(5, 0), UI.INK, 1.0)
			draw_line(c + Vector2(0, -5), c + Vector2(0, 5), UI.INK, 1.0)
		"crown":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 4), c + Vector2(-6, -3), c + Vector2(-3, 0), c + Vector2(0, -5), c + Vector2(3, 0), c + Vector2(6, -3), c + Vector2(6, 4)]), UI.GOLD.darkened(0.15))
		"eye":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(0, -4), c + Vector2(6, 0), c + Vector2(0, 4)]), UI.INK)
			draw_circle(c, 2.0, UI.CREAM)
		"scroll":
			draw_rect(Rect2(c - Vector2(5, 4), Vector2(10, 8)), Color("d9c48f"))
			draw_line(c + Vector2(-3, -1), c + Vector2(3, -1), UI.INK, 1.0)
			draw_line(c + Vector2(-3, 2), c + Vector2(3, 2), UI.INK, 1.0)
		"map":
			draw_rect(Rect2(c - Vector2(6, 4), Vector2(12, 8)), Color("d9c48f"))
			draw_line(c + Vector2(-2, -4), c + Vector2(-2, 4), UI.INK, 1.0)
			draw_line(c + Vector2(2, -4), c + Vector2(2, 4), UI.INK, 1.0)
			draw_circle(c + Vector2(4, -1), 1.5, UI.MULT)
		"clock":
			draw_circle(c, 5.0, UI.INK)
			draw_circle(c, 4.0, UI.CREAM)
			draw_line(c, c + Vector2(0, -3), UI.INK, 1.0)
			draw_line(c, c + Vector2(2, 1), UI.INK, 1.0)
		"pole":
			draw_rect(Rect2(c + Vector2(-5, -5), Vector2(2, 10)), UI.INK)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-3, -5), c + Vector2(6, -2), c + Vector2(-3, 1)]), UI.MULT)
		_:
			FlagArt.draw_pattern_icon(self, r, icon, UI.INK)
