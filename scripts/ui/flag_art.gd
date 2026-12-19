extends RefCounted
## Procedural drawing: flags from their layer lists, pattern glyphs, card backs.

const UI := preload("res://scripts/ui/ui_kit.gd")


static func draw_flag(ci: CanvasItem, rect: Rect2, art: Array) -> void:
	var clip := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	var h := rect.size.y
	for layer in art:
		var t: String = layer["t"]
		var col := Color(String(layer.get("c", "ffffff"))) if typeof(layer.get("c")) == TYPE_STRING else Color.WHITE
		match t:
			"hb", "vb":
				_bands(ci, rect, layer, t == "hb")
			"rect":
				var r: Array = layer["r"]
				var rr := Rect2(_pt(rect, float(r[0]), float(r[1])), Vector2(float(r[2]) * rect.size.x, float(r[3]) * rect.size.y))
				ci.draw_rect(rr.intersection(rect), col)
			"disc":
				var p: Array = layer["p"]
				ci.draw_circle(_pt(rect, float(p[0]), float(p[1])), float(layer["r"]) * h, col)
			"ring":
				var p: Array = layer["p"]
				ci.draw_arc(_pt(rect, float(p[0]), float(p[1])), float(layer["r"]) * h, 0.0, TAU, 40, col, maxf(1.0, float(layer["w"]) * h))
			"star":
				var p: Array = layer["p"]
				var pts := star_points(_pt(rect, float(p[0]), float(p[1])), float(layer["r"]) * h, int(layer.get("n", 5)))
				ci.draw_colored_polygon(pts, col)
			"poly":
				var pts := PackedVector2Array()
				for q in layer["pts"]:
					pts.append(_pt(rect, float(q[0]), float(q[1])))
				_draw_clipped(ci, pts, clip, col)
			"line":
				var a: Array = layer["a"]
				var b: Array = layer["b"]
				var pa := _pt(rect, float(a[0]), float(a[1]))
				var pb := _pt(rect, float(b[0]), float(b[1]))
				var dir := (pb - pa).normalized()
				var n := Vector2(-dir.y, dir.x) * float(layer["w"]) * h * 0.5
				var ext := dir * h * 0.2
				var quad := PackedVector2Array([pa - ext + n, pb + ext + n, pb + ext - n, pa - ext - n])
				_draw_clipped(ci, quad, clip, col)


static func _pt(rect: Rect2, x: float, y: float) -> Vector2:
	return rect.position + Vector2(x * rect.size.x, y * rect.size.y)


static func _bands(ci: CanvasItem, rect: Rect2, layer: Dictionary, horizontal: bool) -> void:
	var cols: Array = layer["c"]
	var ws: Array = layer.get("w", [])
	var total := 0.0
	for i in cols.size():
		total += float(ws[i]) if i < ws.size() else 1.0
	var y0 := float(layer.get("y0", 0.0))
	var y1 := float(layer.get("y1", 1.0))
	var acc := 0.0
	for i in cols.size():
		var w := (float(ws[i]) if i < ws.size() else 1.0) / total
		var r: Rect2
		if horizontal:
			var a := rect.position.y + rect.size.y * (y0 + (y1 - y0) * acc)
			var b := rect.position.y + rect.size.y * (y0 + (y1 - y0) * (acc + w))
			r = Rect2(rect.position.x, a, rect.size.x, b - a + 0.6)
		else:
			var a := rect.position.x + rect.size.x * acc
			var b := rect.position.x + rect.size.x * (acc + w)
			r = Rect2(a, rect.position.y, b - a + 0.6, rect.size.y)
		ci.draw_rect(r.intersection(rect), Color(String(cols[i])))
		acc += w


static func _draw_clipped(ci: CanvasItem, poly: PackedVector2Array, clip: PackedVector2Array, col: Color) -> void:
	for part in Geometry2D.intersect_polygons(poly, clip):
		if (part as PackedVector2Array).size() >= 3:
			ci.draw_colored_polygon(part, col)


static func star_points(c: Vector2, r: float, n: int = 5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var inner := r * (0.4 if n == 5 else 0.62)
	for i in n * 2:
		var ang := -PI / 2.0 + i * PI / n
		var rad := r if i % 2 == 0 else inner
		pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
	return pts


## Small flag-shaped glyph identifying a pattern family.
static func draw_pattern_icon(ci: CanvasItem, r: Rect2, pat: String, col: Color) -> void:
	var p := r.position
	var s := r.size
	match pat:
		"Stripes":
			ci.draw_rect(Rect2(p, Vector2(s.x, s.y / 3.0)), col)
			ci.draw_rect(Rect2(p + Vector2(0, s.y * 2.0 / 3.0), Vector2(s.x, s.y / 3.0)), col)
			ci.draw_rect(r, col, false, 1.5)
		"Bars":
			ci.draw_rect(Rect2(p, Vector2(s.x / 3.0, s.y)), col)
			ci.draw_rect(Rect2(p + Vector2(s.x * 2.0 / 3.0, 0), Vector2(s.x / 3.0, s.y)), col)
			ci.draw_rect(r, col, false, 1.5)
		"Cross":
			ci.draw_rect(r, col, false, 1.5)
			ci.draw_rect(Rect2(p + Vector2(s.x * 0.3, 0), Vector2(s.x * 0.2, s.y)), col)
			ci.draw_rect(Rect2(p + Vector2(0, s.y * 0.38), Vector2(s.x, s.y * 0.24)), col)
		"Disc":
			ci.draw_rect(r, col, false, 1.5)
			ci.draw_circle(r.get_center(), s.y * 0.3, col)
		"Star":
			ci.draw_rect(r, col, false, 1.5)
			ci.draw_colored_polygon(star_points(r.get_center(), s.y * 0.42), col)
		"Wedge":
			ci.draw_rect(r, col, false, 1.5)
			ci.draw_colored_polygon(PackedVector2Array([p, p + Vector2(s.x * 0.55, s.y * 0.5), p + Vector2(0, s.y)]), col)
		_:
			ci.draw_rect(r, col, false, 1.5)


static var _back_sb: StyleBoxFlat


static func draw_card_back(ci: CanvasItem, r: Rect2) -> void:
	if _back_sb == null:
		_back_sb = UI.sb(Color("232a5e"), UI.GOLD, 3, 8)
	ci.draw_style_box(_back_sb, r)
	var inner := r.grow(-9)
	ci.draw_rect(inner, Color("2f3a7a"))
	var step := 12.0
	var y := inner.position.y
	var row := 0
	while y < inner.end.y - 2:
		var x := inner.position.x + (step * 0.5 if row % 2 == 1 else 0.0)
		while x < inner.end.x - 2:
			var dc := Vector2(x + 3, y + 3)
			ci.draw_colored_polygon(PackedVector2Array([dc + Vector2(0, -3), dc + Vector2(3, 0), dc + Vector2(0, 3), dc + Vector2(-3, 0)]), Color("3d4a94"))
			x += step
		y += step * 0.6
		row += 1
	ci.draw_rect(inner, UI.GOLD.darkened(0.3), false, 1.5)
	# emblem: a pennant on a pole
	var c := r.get_center()
	var k := r.size.x / 100.0
	ci.draw_circle(c, 22 * k, Color("1a1f3d"))
	ci.draw_arc(c, 22 * k, 0, TAU, 32, UI.GOLD, 2.0)
	ci.draw_rect(Rect2(c + Vector2(-10, -14) * k, Vector2(3, 30) * k), UI.CREAM)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -14) * k, c + Vector2(13, -8) * k, c + Vector2(-7, -2) * k]), UI.MULT)
