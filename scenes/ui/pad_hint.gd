class_name PadHint
extends Control
## The gamepad controls as a little picture: the D-pad with left and right
## lit for steering, and the four face buttons in their diamond, each used
## one labelled (X go, A brake, B boost). Y is drawn dim to keep the shape.

const FACE_RADIUS := 17.0
const FACE_GAP := 36.0  ## from the middle of the diamond to each button
const INK := Color(0.1, 0.12, 0.25)

var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	custom_minimum_size = Vector2(340, 130)  # as wide as the map and the Helped plaque


func _draw() -> void:
	# The same navy plaque with a gold border as the map and the Helped count.
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.08, 0.1, 0.2, 0.88)
	back.border_color = Color(1.0, 0.85, 0.4)
	back.set_border_width_all(3)
	back.set_corner_radius_all(16)
	draw_style_box(back, Rect2(Vector2.ZERO, size))

	# The D-pad: a plus, with left and right picked out.
	var pad := Vector2(62, 64)
	var arm := 17.0
	var thick := 16.0
	var dark := Color(0.2, 0.22, 0.3)
	draw_rect(Rect2(pad - Vector2(thick * 0.5 + 2, arm + thick * 0.5 + 2), Vector2(thick + 4, (arm + thick * 0.5) * 2 + 4)), INK)
	draw_rect(Rect2(pad - Vector2(arm + thick * 0.5 + 2, thick * 0.5 + 2), Vector2((arm + thick * 0.5) * 2 + 4, thick + 4)), INK)
	draw_rect(Rect2(pad - Vector2(thick * 0.5, arm + thick * 0.5), Vector2(thick, (arm + thick * 0.5) * 2)), dark)
	var lit := Color(1.0, 0.85, 0.4)
	for sgn: float in [-1.0, 1.0]:
		var tip := pad + Vector2(sgn * (arm + thick * 0.5), 0)
		draw_rect(Rect2(Vector2(minf(tip.x, pad.x), pad.y - thick * 0.5), Vector2(absf(tip.x - pad.x), thick)), lit)
		# A little arrow on each lit arm.
		var a := pad + Vector2(sgn * (arm + 2.0), 0)
		draw_colored_polygon(PackedVector2Array([a + Vector2(sgn * 5, 0), a + Vector2(-sgn * 3, -5), a + Vector2(-sgn * 3, 5)]), INK)
	draw_rect(Rect2(pad - Vector2(thick, thick) * 0.5, Vector2(thick, thick)), lit)
	_text("Steer", pad + Vector2(0, arm + thick * 0.5 + 24), HORIZONTAL_ALIGNMENT_CENTER)

	# The face buttons.
	var c := Vector2(205, 64)
	_button(c + Vector2(0, -FACE_GAP), "Y", Color(0.95, 0.8, 0.25), true)
	_button(c + Vector2(-FACE_GAP, 0), "X", Color(0.3, 0.55, 1.0), false)
	_button(c + Vector2(FACE_GAP, 0), "B", Color(0.95, 0.3, 0.28), false)
	_button(c + Vector2(0, FACE_GAP), "A", Color(0.35, 0.8, 0.35), false)
	_text("Go", c + Vector2(-FACE_GAP - FACE_RADIUS - 6, 7), HORIZONTAL_ALIGNMENT_RIGHT)
	_text("Boost", c + Vector2(FACE_GAP + FACE_RADIUS + 6, 7), HORIZONTAL_ALIGNMENT_LEFT)
	_text("Brake", c + Vector2(FACE_RADIUS + 8, FACE_GAP + 7), HORIZONTAL_ALIGNMENT_LEFT)


func _button(at: Vector2, letter: String, color: Color, dim: bool) -> void:
	if dim:
		color = Color(color, 0.25)
	draw_circle(at, FACE_RADIUS + 2.5, Color(INK, 0.5 if dim else 1.0))
	draw_circle(at, FACE_RADIUS, color)
	var ink := Color(1, 1, 1, 0.35 if dim else 1.0)
	draw_string(_font, at + Vector2(-FACE_RADIUS, 7), letter, HORIZONTAL_ALIGNMENT_CENTER, FACE_RADIUS * 2.0, 20, ink)


func _text(words: String, at: Vector2, align: HorizontalAlignment) -> void:
	var w := 90.0
	var x := at.x - w * 0.5
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		x = at.x - w
	elif align == HORIZONTAL_ALIGNMENT_LEFT:
		x = at.x
	draw_string_outline(_font, Vector2(x, at.y), words, align, w, 19, 5, Color.BLACK)
	draw_string(_font, Vector2(x, at.y), words, align, w, 19, Color.WHITE)
