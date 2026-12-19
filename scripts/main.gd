extends Node
## Root: owns the background, screen switching, popups, tooltips, overlays
## and the CRT post-process.

const UI := preload("res://scripts/ui/ui_kit.gd")
const HandData := preload("res://scripts/data/hand_data.gd")
const FlagData := preload("res://scripts/data/flag_data.gd")
const FlagArt := preload("res://scripts/ui/flag_art.gd")
const ConsData := preload("res://scripts/data/consumable_data.gd")
const TitleScreen := preload("res://scripts/screens/title_screen.gd")
const BlindScreen := preload("res://scripts/screens/blind_screen.gd")
const RoundScreen := preload("res://scripts/screens/round_screen.gd")
const ShopScreen := preload("res://scripts/screens/shop_screen.gd")
const GameOverScreen := preload("res://scripts/screens/game_over_screen.gd")
const BG_SHADER := preload("res://shaders/background.gdshader")
const CRT_SHADER := preload("res://shaders/crt.gdshader")

const THEMES := {
	"title": [Color("101433"), Color("1b2258"), Color("7a1f33")],
	"round": [Color("0c1a33"), Color("142a52"), Color("1f5a7a")],
	"crisis": [Color("2a0c14"), Color("42121f"), Color("8a6a14")],
	"shop": [Color("0b2520"), Color("123a30"), Color("6b4a14")],
	"victory": [Color("2a220c"), Color("473a12"), Color("1f6a3a")],
	"defeat": [Color("1a1020"), Color("2a1830"), Color("5a1020")],
}

var bg_mat: ShaderMaterial
var ui_layer: CanvasLayer
var screen_root: Control
var fx_root: Control
var modal_root: Control
var fade: ColorRect
var crt_rect: ColorRect
var tip_panel: PanelContainer
var tip_title: Label
var tip_body: RichTextLabel
var current: Control
var _switching := false
var _shake := 0.0
var _tip_anchor := Rect2()


func _ready() -> void:
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)
	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = BG_SHADER
	var start: Array = THEMES["title"]
	bg_mat.set_shader_parameter("col_a", start[0])
	bg_mat.set_shader_parameter("col_b", start[1])
	bg_mat.set_shader_parameter("col_accent", start[2])
	bg.material = bg_mat
	bg_layer.add_child(bg)

	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	screen_root = Control.new()
	screen_root.size = Vector2(1280, 720)
	screen_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(screen_root)

	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 5
	add_child(fx_layer)
	modal_root = Control.new()
	modal_root.size = Vector2(1280, 720)
	modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(modal_root)
	fx_root = Control.new()
	fx_root.size = Vector2(1280, 720)
	fx_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(fx_root)
	_build_tooltip(fx_layer)
	fade = ColorRect.new()
	fade.size = Vector2(1280, 720)
	fade.color = Color(0.02, 0.02, 0.05, 1.0)
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	fx_layer.add_child(fade)

	var crt_layer := CanvasLayer.new()
	crt_layer.layer = 20
	add_child(crt_layer)
	crt_rect = ColorRect.new()
	crt_rect.size = Vector2(1280, 720)
	crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var crt_mat := ShaderMaterial.new()
	crt_mat.shader = CRT_SHADER
	crt_rect.material = crt_mat
	crt_layer.add_child(crt_rect)
	apply_settings()

	if "--autotest" in OS.get_cmdline_user_args():
		var t: Node = load("res://tools/autotest.gd").new()
		add_child(t)
		return
	show_title()


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = move_toward(_shake, 0.0, delta * 30.0)
		ui_layer.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	elif ui_layer.offset != Vector2.ZERO:
		ui_layer.offset = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and modal_root.get_child_count() > 0:
		close_modals()


# --- screens -----------------------------------------------------------

func _switch(screen: Control) -> void:
	if _switching:
		screen.queue_free()
		return
	_switching = true
	hide_tip()
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.16)
	await tw.finished
	close_modals()
	for c in fx_root.get_children():
		c.queue_free()
	if current:
		current.queue_free()
	current = screen
	screen_root.add_child(screen)
	tw = create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.22)
	await tw.finished
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_switching = false


func show_title() -> void:
	var s := TitleScreen.new()
	s.setup(self)
	_switch(s)


func new_run(seed_value: int = -1) -> void:
	Game.new_run(seed_value)
	show_blind_select()


func show_blind_select() -> void:
	var s := BlindScreen.new()
	s.setup(self)
	_switch(s)


func start_round() -> void:
	var s := RoundScreen.new()
	s.setup(self)
	_switch(s)


func show_shop() -> void:
	var s := ShopScreen.new()
	s.setup(self)
	_switch(s)


func show_game_over(won: bool) -> void:
	var s := GameOverScreen.new()
	s.setup(self, won)
	_switch(s)


func set_bg_theme(theme: String) -> void:
	var cols: Array = THEMES.get(theme, THEMES["round"])
	var tw := create_tween().set_parallel(true)
	tw.tween_property(bg_mat, "shader_parameter/col_a", cols[0], 0.8)
	tw.tween_property(bg_mat, "shader_parameter/col_b", cols[1], 0.8)
	tw.tween_property(bg_mat, "shader_parameter/col_accent", cols[2], 0.8)


func apply_settings() -> void:
	crt_rect.visible = bool(Game.settings.get("crt", true))


func shake_screen(amount: float) -> void:
	_shake = maxf(_shake, amount)


# --- popups & tooltip --------------------------------------------------

func popup_box(text: String, pos: Vector2, color: Color, font_size: int = 20, dur: float = 0.85) -> void:
	var pc := PanelContainer.new()
	var st := UI.sb(color, UI.INK, 2, 6, 3)
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 1
	st.content_margin_bottom = 3
	pc.add_theme_stylebox_override("panel", st)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.label(text, font_size, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER, 4)
	pc.add_child(l)
	fx_root.add_child(pc)
	var s := pc.get_combined_minimum_size()
	pc.size = s
	pc.pivot_offset = s / 2.0
	pc.position = pos - s / 2.0
	pc.scale = Vector2(0.3, 0.3)
	var tw := pc.create_tween().set_parallel(true)
	tw.tween_property(pc, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pc, "position:y", pc.position.y - 34.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(pc, "modulate:a", 0.0, dur * 0.35).set_delay(dur * 0.65)
	tw.chain().tween_callback(pc.queue_free)


func _build_tooltip(layer: CanvasLayer) -> void:
	tip_panel = PanelContainer.new()
	var st := UI.sb(Color("10142c"), UI.CREAM, 2, 8, 4)
	st.set_content_margin_all(10)
	tip_panel.add_theme_stylebox_override("panel", st)
	tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_panel.visible = false
	tip_panel.z_index = 50
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 4)
	tip_panel.add_child(vb)
	tip_title = UI.label("", 18, UI.GOLD, true, HORIZONTAL_ALIGNMENT_LEFT, 0)
	vb.add_child(tip_title)
	tip_body = RichTextLabel.new()
	tip_body.bbcode_enabled = true
	tip_body.fit_content = true
	tip_body.scroll_active = false
	tip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_body.custom_minimum_size = Vector2(250, 0)
	tip_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_body.add_theme_font_override("normal_font", UI.FONT)
	tip_body.add_theme_font_size_override("normal_font_size", 15)
	tip_body.add_theme_color_override("default_color", UI.TEXT)
	vb.add_child(tip_body)
	layer.add_child(tip_panel)


func show_tip(title: String, body: String, anchor: Rect2) -> void:
	tip_title.text = title
	tip_body.text = UI.colorize(body)
	_tip_anchor = anchor
	tip_panel.visible = true
	tip_panel.modulate.a = 0.0
	tip_panel.reset_size()
	_place_tip.call_deferred()


func _place_tip() -> void:
	if not tip_panel.visible:
		return
	tip_panel.reset_size()
	var s := tip_panel.size
	var pos := Vector2(_tip_anchor.get_center().x - s.x / 2.0, _tip_anchor.position.y - s.y - 12.0)
	if pos.y < 6.0:
		pos.y = _tip_anchor.end.y + 12.0
	pos.x = clampf(pos.x, 6.0, 1274.0 - s.x)
	pos.y = clampf(pos.y, 6.0, 714.0 - s.y)
	tip_panel.position = pos
	tip_panel.modulate.a = 1.0


func hide_tip() -> void:
	tip_panel.visible = false


# --- modals ------------------------------------------------------------

func _modal(w: float, h: float, border: Color) -> Panel:
	hide_tip()
	var root := Control.new()
	root.size = Vector2(1280, 720)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_root.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.size = root.size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var p := UI.panel(Vector2((1280 - w) / 2.0, (720 - h) / 2.0), Vector2(w, h), UI.PANEL, border, 4, 16)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(p)
	p.pivot_offset = p.size / 2.0
	p.scale = Vector2(0.85, 0.85)
	p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return p


func close_modals() -> void:
	for c in modal_root.get_children():
		c.queue_free()


func confirm(text: String, on_yes: Callable) -> void:
	var p := _modal(520, 220, UI.MULT)
	var l := UI.wrapped(UI.label(text, 22, UI.TEXT, true), Vector2(30, 24), Vector2(460, 90))
	p.add_child(l)
	var yes := UI.button("Yes", UI.MULT, Vector2(180, 54), 22)
	yes.position = Vector2(60, 140)
	yes.pressed.connect(func():
		close_modals()
		on_yes.call()
	)
	p.add_child(yes)
	var no := UI.button("No", UI.STEEL, Vector2(180, 54), 22)
	no.position = Vector2(280, 140)
	no.pressed.connect(close_modals)
	p.add_child(no)


func show_run_info() -> void:
	var p := _modal(1000, 620, UI.PURPLE)
	p.add_child(UI.place(UI.label("RUN INFO", 30, UI.PURPLE.lightened(0.3), true, HORIZONTAL_ALIGNMENT_CENTER, 6), Vector2(0, 12), Vector2(1000, 40)))
	p.add_child(UI.place(UI.label("FORMATIONS", 15, UI.DIM, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(30, 58), Vector2(300, 20)))
	var order: Array = HandData.ORDER.duplicate()
	order.reverse()
	for i in order.size():
		var h: String = order[i]
		var lvl: int = Game.hand_levels.get(h, 1)
		var y := 82.0 + i * 50.0
		var row := UI.panel(Vector2(24, y), Vector2(600, 44), UI.PANEL_2, Color(0, 0, 0, 0), 0, 8)
		p.add_child(row)
		row.add_child(UI.place(UI.label("Lv.%d" % lvl, 16, UI.GOLD, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(12, 0), Vector2(60, 44)))
		row.add_child(UI.place(UI.label(HandData.hname(h), 18, UI.TEXT, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(70, 0), Vector2(200, 26)))
		row.add_child(UI.place(UI.label(HandData.HANDS[h]["desc"], 11, UI.DIM, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(70, 24), Vector2(290, 18)))
		var cb := UI.panel(Vector2(372, 7), Vector2(76, 30), UI.PRESTIGE.darkened(0.1), Color(0, 0, 0, 0), 0, 6)
		row.add_child(cb)
		cb.add_child(UI.place(UI.label(str(HandData.chips(h, lvl)), 17, Color.WHITE, true), Vector2.ZERO, Vector2(76, 30)))
		row.add_child(UI.place(UI.label("×", 18, UI.MULT, true), Vector2(448, 7), Vector2(22, 30)))
		var mb := UI.panel(Vector2(470, 7), Vector2(60, 30), UI.MULT.darkened(0.1), Color(0, 0, 0, 0), 0, 6)
		row.add_child(mb)
		mb.add_child(UI.place(UI.label(str(HandData.mult(h, lvl)), 17, Color.WHITE, true), Vector2.ZERO, Vector2(60, 30)))
		row.add_child(UI.place(UI.label("#%d" % int(Game.hand_counts.get(h, 0)), 15, UI.DIM, false, HORIZONTAL_ALIGNMENT_RIGHT), Vector2(530, 0), Vector2(60, 44)))

	# deck composition
	p.add_child(UI.place(UI.label("YOUR DECK  (%d flags)" % Game.deck.size(), 15, UI.DIM, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(650, 58), Vector2(330, 20)))
	var conts := {}
	var pats := {}
	var stamps := {}
	for c in Game.deck:
		var f := FlagData.get_flag(c["flag"])
		conts[f["cont"]] = int(conts.get(f["cont"], 0)) + 1
		pats[f["pat"]] = int(pats.get(f["pat"], 0)) + 1
		var s := String(c.get("stamp", ""))
		if s != "":
			stamps[s] = int(stamps.get(s, 0)) + 1
	var y2 := 86.0
	for cn in FlagData.CONTINENTS:
		var col := Color(String(FlagData.CONT_COLORS[cn]))
		var pill := UI.panel(Vector2(650, y2), Vector2(150, 30), col, UI.INK, 2, 6)
		p.add_child(pill)
		pill.add_child(UI.place(UI.label(cn, 15, Color.WHITE, true), Vector2.ZERO, Vector2(150, 30)))
		p.add_child(UI.place(UI.label(str(conts.get(cn, 0)), 18, UI.TEXT, true, HORIZONTAL_ALIGNMENT_LEFT), Vector2(812, y2), Vector2(40, 30)))
		y2 += 36.0
	var y3 := 86.0
	for pt in FlagData.PATTERNS:
		var icon := Control.new()
		icon.position = Vector2(870, y3 + 7)
		icon.size = Vector2(22, 15)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.draw.connect(func(): FlagArt.draw_pattern_icon(icon, Rect2(Vector2.ZERO, icon.size), pt, UI.CREAM))
		p.add_child(icon)
		p.add_child(UI.place(UI.label("%s  %d" % [pt, int(pats.get(pt, 0))], 15, UI.TEXT, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(900, y3), Vector2(100, 30)))
		y3 += 36.0
	var stamp_text := "Stamped flags: "
	if stamps.is_empty():
		stamp_text += "none"
	else:
		var parts := []
		for k in stamps:
			parts.append("%s x%d" % [ConsData.STAMPS[k]["name"], stamps[k]])
		stamp_text += ", ".join(PackedStringArray(parts))
	var sl := UI.wrapped(UI.label(stamp_text, 14, UI.CREAM, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(650, 310), Vector2(330, 40))
	p.add_child(sl)
	var how := "HOW TO SCORE\nFormation Prestige + each scoring flag's Prestige, then × Mult. Patterns work like ranks, continents like suits. Diplomats and stamps add the rest."
	var hl := UI.wrapped(UI.label(how, 13, UI.DIM, false, HORIZONTAL_ALIGNMENT_LEFT), Vector2(650, 360), Vector2(330, 130))
	p.add_child(hl)
	var close := UI.button("Close", UI.PURPLE, Vector2(200, 54), 22)
	close.position = Vector2(715, 540)
	close.pressed.connect(close_modals)
	p.add_child(close)
