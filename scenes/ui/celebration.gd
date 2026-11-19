class_name Celebration
extends Control
## The "you won" screen, once everyone is helped and the doctor is home:
## confetti, the doctor jumping for joy, everyone helped popping up one by
## one with a chime, the time the night took, and a button to play again.
## Built in code like the rest of the HUD; runs while the game is paused.

const GOLD := Color(1.0, 0.85, 0.4)
const NAVY := Color(0.08, 0.1, 0.2)
const GUARD_SECONDS := 1.2  ## the button ignores presses this long, so held keys don't skip it

var finish_seconds := 0.0

var _button: Button
var _doctor: TextureRect
var _faces: Array[Control] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modulate.a = 0.0

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_add_confetti()

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", _style(Color(NAVY, 0.97), GOLD, 6, 34, 26))
	center.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 36)
	panel.add_child(row)

	# The doctor, jumping for joy.
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(290, 500)
	row.add_child(stage)
	_doctor = TextureRect.new()
	_doctor.texture = Art.body(&"doctor", true)
	if _doctor.texture == null:
		_doctor.texture = Art.head(&"doctor", true)
	_doctor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_doctor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_doctor.size = Vector2(270, 460)
	_doctor.position = Vector2(10, 30)
	_doctor.pivot_offset = Vector2(135, 460)  # sway from the feet
	stage.add_child(_doctor)

	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.custom_minimum_size.x = 640
	words.add_theme_constant_override(&"separation", 18)
	row.add_child(words)
	var title := _label("You did it!", 72, words)
	title.add_theme_color_override(&"font_color", GOLD)
	var sub := _label("Merry Christmas, Doctor!", 40, words)
	sub.add_theme_color_override(&"font_color", Color(1.0, 0.93, 0.75))
	var count := GameState.level.patients.size() if GameState.level != null else 8
	var text := _label("You helped all %d people,\nand you made it home for Christmas." % count, 28, words)
	text.autowrap_mode = TextServer.AUTOWRAP_OFF

	var faces := HBoxContainer.new()
	faces.alignment = BoxContainer.ALIGNMENT_CENTER
	faces.add_theme_constant_override(&"separation", 6)
	words.add_child(faces)
	if GameState.level != null:
		for patient in GameState.level.patients:
			var face := TextureRect.new()
			face.texture = Art.head(patient.id, true)
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.custom_minimum_size = Vector2(72, 72)
			face.pivot_offset = Vector2(36, 36)
			face.scale = Vector2.ZERO
			faces.add_child(face)
			_faces.append(face)

	if finish_seconds > 0.0:
		var secs := int(finish_seconds)
		var time := _label("Your time: %d:%02d" % [secs / 60, secs % 60], 30, words)
		time.add_theme_color_override(&"font_color", Color(0.6, 1.0, 0.65))

	_button = Button.new()
	_button.text = "Play again"
	_button.custom_minimum_size = Vector2(320, 68)
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.add_theme_font_size_override(&"font_size", 32)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_disabled_color"]:
		_button.add_theme_color_override(state, Color(0.1, 0.12, 0.25))
	_button.add_theme_stylebox_override(&"normal", _style(Color(0.95, 0.78, 0.35), Color(0.1, 0.12, 0.25), 3, 10, 16))
	_button.add_theme_stylebox_override(&"hover", _style(Color(1.0, 0.9, 0.5), Color.WHITE, 4, 10, 16))
	_button.add_theme_stylebox_override(&"focus", _style(Color(1.0, 0.9, 0.5), Color.WHITE, 4, 10, 16))
	_button.add_theme_stylebox_override(&"pressed", _style(Color(0.85, 0.65, 0.25), Color.WHITE, 4, 10, 16))
	_button.add_theme_stylebox_override(&"disabled", _style(Color(0.6, 0.55, 0.45), Color(0.1, 0.12, 0.25), 3, 10, 16))
	_button.disabled = true
	_button.pressed.connect(_play_again)
	words.add_child(_button)

	_animate()


func _animate() -> void:
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
	# The doctor hops and sways, over and over.
	var hop := create_tween().set_loops()
	hop.tween_property(_doctor, "position:y", -10.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.parallel().tween_property(_doctor, "rotation", 0.06, 0.28)
	hop.tween_property(_doctor, "position:y", 30.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	hop.tween_property(_doctor, "position:y", -10.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.parallel().tween_property(_doctor, "rotation", -0.06, 0.28)
	hop.tween_property(_doctor, "position:y", 30.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# Everyone helped pops up in turn, each with a little chime.
	for i in _faces.size():
		var pop := create_tween()
		pop.tween_interval(0.6 + i * 0.22)
		pop.tween_callback(func() -> void: Sfx.play(&"pickup", -8.0, 1.0 + i * 0.06))
		pop.tween_property(_faces[i], "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(GUARD_SECONDS).timeout.connect(func() -> void:
		_button.disabled = false
		_button.grab_focus())


func _add_confetti() -> void:
	var colours: Array[Color] = [Color(1.0, 0.3, 0.3), Color(1.0, 0.85, 0.3), Color(0.4, 0.9, 0.5),
			Color(0.4, 0.7, 1.0), Color(1.0, 0.55, 0.85), Color.WHITE]
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ramp.offsets = PackedFloat32Array([0.0, 0.17, 0.33, 0.5, 0.67, 0.83])
	ramp.colors = PackedColorArray(colours)
	var width := get_viewport_rect().size.x
	var c := CPUParticles2D.new()
	c.position = Vector2(width * 0.5, -20)
	c.amount = 180
	c.lifetime = 5.0
	c.preprocess = 2.0  # the screen starts already full of falling confetti
	c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	c.emission_rect_extents = Vector2(width * 0.55, 10)
	c.direction = Vector2(0, 1)
	c.spread = 25.0
	c.gravity = Vector2(0, 160)
	c.initial_velocity_min = 60.0
	c.initial_velocity_max = 180.0
	c.angular_velocity_min = -360.0
	c.angular_velocity_max = 360.0
	c.angle_min = 0.0
	c.angle_max = 360.0
	c.scale_amount_min = 7.0
	c.scale_amount_max = 13.0
	c.color_initial_ramp = ramp
	c.damping_min = 10.0
	c.damping_max = 30.0
	add_child(c)


## Enter, Space or any face button plays again, once the guard has passed.
func _input(event: InputEvent) -> void:
	if _button == null or _button.disabled or not event.is_pressed() or event.is_echo():
		return
	var go := false
	if event is InputEventJoypadButton:
		go = (event as InputEventJoypadButton).button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]
	elif event is InputEventKey:
		go = (event as InputEventKey).physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	if go:
		get_viewport().set_input_as_handled()
		_play_again()


func _play_again() -> void:
	_button.disabled = true
	Sfx.play(&"card")
	Events.restart_requested.emit()


func _label(words: String, size: int, parent: Node) -> Label:
	var l := Label.new()
	l.text = words
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_outline_color", Color.BLACK)
	l.add_theme_constant_override(&"outline_size", 8)
	parent.add_child(l)
	return l


func _style(bg: Color, border: Color, border_width: int, margin: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s
