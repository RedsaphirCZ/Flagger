extends RefCounted
## Shared palette, fonts and widget factories.

# Ligatures are switched off: the pixel font's "fi"/"fl" ligatures read badly.
static var FONT: Font = _no_ligatures(preload("res://assets/fonts/PixelifySans-Regular.ttf"))
static var FONT_BOLD: Font = _no_ligatures(preload("res://assets/fonts/PixelifySans-Bold.ttf"))

const PANEL := Color("161b38")
const PANEL_2 := Color("222a52")
const EDGE := Color("39447f")
const CREAM := Color("f2e8cf")
const INK := Color("1a1423")
const PRESTIGE := Color("3aa0ff")
const MULT := Color("ff4d5e")
const GOLD := Color("ffc94a")
const GREEN := Color("3ccf7a")
const ORANGE := Color("ff9a3c")
const PURPLE := Color("9b6bff")
const STEEL := Color("5a6694")
const TEXT := Color("eef1ff")
const DIM := Color("8f97c4")

static var _rules: Array = []


static func _no_ligatures(base: Font) -> Font:
	var fv := FontVariation.new()
	fv.base_font = base
	var ts := TextServerManager.get_primary_interface()
	fv.opentype_features = {ts.name_to_tag("liga"): 0, ts.name_to_tag("clig"): 0}
	return fv


static func sb(bg: Color, border: Color = Color(0, 0, 0, 0), bw: int = 0, radius: int = 8, shadow: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(8)
	s.anti_aliasing = false
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.45)
		s.shadow_size = 1
		s.shadow_offset = Vector2(0, shadow)
	return s


static func panel(pos: Vector2, size: Vector2, bg: Color, border: Color = EDGE, bw: int = 3, radius: int = 10) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.add_theme_stylebox_override("panel", sb(bg, border, bw, radius, 4))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func label(text: String, size: int = 18, color: Color = TEXT, bold: bool = false,
		align: int = HORIZONTAL_ALIGNMENT_CENTER, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", FONT_BOLD if bold else FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.09))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func place(c: Control, pos: Vector2, size: Vector2) -> Control:
	c.position = pos
	c.size = size
	return c


## Like place(), for a label that wraps. Wrapping must be on before sizing,
## or the label keeps the width of its unwrapped text.
static func wrapped(l: Label, pos: Vector2, size: Vector2) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = pos
	l.size = size
	return l


static func button(text: String, color: Color, size: Vector2 = Vector2(160, 48), font_size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.size = size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", FONT_BOLD)
	b.add_theme_font_size_override("font_size", font_size)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4))
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
	recolor(b, color)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func():
		if not b.disabled:
			Sfx.play("hover")
	)
	b.pressed.connect(func(): Sfx.play("click"))
	return b


static func recolor(b: Button, color: Color) -> void:
	b.add_theme_stylebox_override("normal", sb(color, Color(0, 0, 0, 0), 0, 10, 5))
	b.add_theme_stylebox_override("hover", sb(color.lightened(0.15), Color(1, 1, 1, 0.6), 2, 10, 5))
	b.add_theme_stylebox_override("pressed", sb(color.darkened(0.12), Color(0, 0, 0, 0), 0, 10, 1))
	b.add_theme_stylebox_override("hover_pressed", sb(color.darkened(0.12), Color(0, 0, 0, 0), 0, 10, 1))
	b.add_theme_stylebox_override("disabled", sb(Color(0.3, 0.32, 0.44), Color(0, 0, 0, 0), 0, 10, 3))


## Wraps rules text in BBCode so numbers and keywords read at a glance.
static func colorize(s: String) -> String:
	if _rules.is_empty():
		var defs := [
			["(x[0-9.]+ Mult)", "[color=#ff6b7a]$1[/color]"],
			["([+-][0-9]+ Mult)", "[color=#ff6b7a]$1[/color]"],
			["([+-][0-9]+ Prestige)", "[color=#5cb3ff]$1[/color]"],
			["([+-]?\\$[0-9]+)", "[color=#ffc94a]$1[/color]"],
			["\\b(red)\\b", "[color=#ff5a5e]$1[/color]"],
			["\\b(blue)\\b", "[color=#5c8fff]$1[/color]"],
			["\\b(green)\\b", "[color=#4fd07f]$1[/color]"],
			["\\b(yellow)\\b", "[color=#f5c518]$1[/color]"],
			["\\b(orange)\\b", "[color=#f08a24]$1[/color]"],
			["\\b(black)\\b", "[color=#a0a0b0]$1[/color]"],
			["\\b(Europe|Asia|Africa|Americas|Oceania)\\b", "[color=#b8c4ff]$1[/color]"],
		]
		for d in defs:
			var re := RegEx.new()
			re.compile(d[0])
			_rules.append([re, d[1]])
	var out := s
	for r in _rules:
		out = (r[0] as RegEx).sub(out, r[1], true)
	return out


static func fmt(n: Variant) -> String:
	var v := float(n)
	if absf(v) >= 1e12:
		return "%.3e" % v
	var s := str(int(v))
	var neg := s.begins_with("-")
	if neg:
		s = s.substr(1)
	var out := ""
	var cnt := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		cnt += 1
		if cnt % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if neg else "") + out


static func fmt_mult(m: float) -> String:
	if m >= 1e6:
		return fmt(m)
	if is_equal_approx(m, roundf(m)):
		return str(int(roundf(m)))
	var s := "%.2f" % m
	while s.ends_with("0"):
		s = s.substr(0, s.length() - 1)
	return s


static func pulse(c: CanvasItem, amount: float = 0.25) -> void:
	if c is Control:
		(c as Control).pivot_offset = (c as Control).size * 0.5
	c.scale = Vector2.ONE * (1.0 + amount)
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
