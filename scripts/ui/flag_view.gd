extends Control
## Draws one flag filling its rect, with an animated cloth ripple.

const FlagArt := preload("res://scripts/ui/flag_art.gd")
const UI := preload("res://scripts/ui/ui_kit.gd")
const CLOTH := preload("res://shaders/cloth.gdshader")

static var _mat: ShaderMaterial

var art: Array = []:
	set(v):
		art = v
		queue_redraw()
var border := 2.0
var cloth := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cloth:
		if _mat == null:
			_mat = ShaderMaterial.new()
			_mat.shader = CLOTH
		material = _mat


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	FlagArt.draw_flag(self, r, art)
	if border > 0.0:
		draw_rect(r, UI.INK, false, border)
