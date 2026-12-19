extends Control
## Title: bouncing logo over a parade of flags.

const UI := preload("res://scripts/ui/ui_kit.gd")
const FlagData := preload("res://scripts/data/flag_data.gd")
const FlagView := preload("res://scripts/ui/flag_view.gd")

const LOGO := "FLAGGER"
const LOGO_COLORS := [Color("ff4d5e"), Color("f2e8cf"), Color("3aa0ff"), Color("ffc94a"), Color("3ccf7a"), Color("f2e8cf"), Color("ff4d5e")]

var main: Node
var letters: Array = []
var parade: Array = []
var crt_btn: Button


func setup(m: Node) -> void:
	main = m


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.set_bg_theme("title")

	# parade of flags on poles along the bottom
	var ids: Array = FlagData.ids()
	ids.shuffle()
	for i in 12:
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.position = Vector2(i * 120.0, 560 + (i % 2) * 22)
		add_child(holder)
		var pole := ColorRect.new()
		pole.color = Color("c9b98f")
		pole.size = Vector2(4, 150)
		pole.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(pole)
		var fv := FlagView.new()
		fv.art = FlagData.get_flag(ids[i % ids.size()])["art"]
		fv.position = Vector2(4, 2)
		fv.size = Vector2(72, 48)
		holder.add_child(fv)
		parade.append(holder)

	var w := 112.0
	var start := 640.0 - LOGO.length() * w / 2.0
	for i in LOGO.length():
		var l := UI.label(LOGO[i], 120, LOGO_COLORS[i], true, HORIZONTAL_ALIGNMENT_CENTER, 18)
		l.position = Vector2(start + i * w, 70)
		l.size = Vector2(w, 140)
		l.pivot_offset = l.size / 2.0
		add_child(l)
		letters.append(l)

	var sub := UI.place(UI.label("A  VEXILLOLOGICAL  ROGUELIKE", 22, UI.GOLD, true, HORIZONTAL_ALIGNMENT_CENTER, 6), Vector2(0, 222), Vector2(1280, 30))
	add_child(sub)

	var play := UI.button("New Run", UI.GREEN, Vector2(280, 66), 28)
	play.position = Vector2(500, 300)
	play.pressed.connect(func(): main.new_run())
	add_child(play)
	crt_btn = UI.button("", UI.PRESTIGE, Vector2(280, 52), 20)
	crt_btn.position = Vector2(500, 382)
	crt_btn.pressed.connect(_toggle_crt)
	add_child(crt_btn)
	var quit := UI.button("Quit", UI.MULT, Vector2(280, 52), 20)
	quit.position = Vector2(500, 450)
	quit.pressed.connect(func(): get_tree().quit())
	add_child(quit)
	_update_crt_label()
	add_child(UI.place(UI.label("v0.1  ·  Godot 4.8", 13, UI.DIM, false, HORIZONTAL_ALIGNMENT_RIGHT), Vector2(980, 692), Vector2(285, 20)))


func _toggle_crt() -> void:
	Game.settings["crt"] = not Game.settings["crt"]
	main.apply_settings()
	_update_crt_label()


func _update_crt_label() -> void:
	crt_btn.text = "CRT Filter: %s" % ("On" if Game.settings["crt"] else "Off")


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in letters.size():
		var l: Label = letters[i]
		l.position.y = 70 + sin(t * 2.2 + i * 0.6) * 10.0
		l.rotation = sin(t * 1.6 + i * 0.9) * 0.06
	for h in parade:
		h.position.x -= delta * 40.0
		if h.position.x < -100:
			h.position.x += parade.size() * 120.0
