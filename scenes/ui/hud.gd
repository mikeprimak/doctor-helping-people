class_name Hud
extends CanvasLayer
## The in-game screen: the people met so far and what they need, the bag,
## the map, how many have been helped, the horse's energy, story cards,
## pause and the ending. It only listens to Events and reads GameState; no
## game rules live here.
##
## Everything anyone says arrives as a story card in the middle of the
## screen. The night stops while a card is up and it stays until its button
## is pressed, so there is as long as you like to read it.
##
## Pictures come from Art (by file name); anything without one falls back to
## a coloured tile.

const GOLD := Color(1.0, 0.85, 0.4)
const NAVY := Color(0.08, 0.1, 0.2)
## A card's button ignores presses for this long after it appears, so a key
## still held from driving does not close it unread.
const CARD_GUARD_SECONDS := 0.4
const MAP_WIDTH := 340.0  ## the map is tall and narrow; the plaque under it matches
const MAP_TOP := 50.0  ## room above the map for its title

var sleigh: Sleigh
var town: Town
## Dev runs set this: cards are dropped instead of stopping the night.
var auto_dismiss := false

var _calls: VBoxContainer
var _bag: HBoxContainer
var _progress: Label
var _progress_panel: PanelContainer
var _faces: Dictionary = {}  ## patient id -> TextureRect: grey until helped, then in colour
var _grey: ShaderMaterial
var _shown_helped := -1
var _pad_hint: PadHint
var _pad_title: Label
var _stamina_fill: Panel
var _stamina_style: StyleBoxFlat
var _stamina_note: Label
var _hint: Label
var _map: MiniMap

var _card_root: Control
var _card_panel: PanelContainer
var _card_style: StyleBoxFlat
var _card_picture: TextureRect
var _card_title: Label
var _card_text: Label
var _card_speech: PanelContainer
var _card_speech_label: Label
var _card_needs: HBoxContainer
var _card_bonus: Label
var _card_faces: HBoxContainer
var _card_button: Button
var _card_key: Label
var _card_queue: Array[Dictionary] = []
var _card_open := false
var _card_again := false
var _told: Dictionary = {}  ## patient id -> true once their "before" card has been shown

var _card_gave: Label  ## "You gave the Baker a pot of honey."
var _fly_layer: Control  ## the given items flying from the bag to the person

var _banner: PanelContainer
var _banner_style: StyleBoxFlat
var _banner_title: Label
var _banner_text: Label
var _banner_tween: Tween
var _banner_next: Dictionary = {}  ## the banner to show when the open card closes

var _pause_root: Control
var _pause_resume: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_calls = VBoxContainer.new()
	_calls.position = Vector2(20, 20)
	_calls.add_theme_constant_override(&"separation", 6)
	add_child(_calls)

	# The map, top-right, with the count under it.
	_map = MiniMap.new()
	_map.town = town
	_map.sleigh = sleigh
	_place(_map, 1.0, 0.0, -20 - MAP_WIDTH, MAP_TOP, -20, MAP_TOP + MiniMap.height_for(MAP_WIDTH))
	_heading("Town Map", 1.0, 0.0, -20 - MAP_WIDTH, MAP_TOP - 34, -20, MAP_TOP - 2)
	add_child(_map)
	_build_progress()

	# The horse's energy, bottom-left.
	var stamina := Control.new()
	_place(stamina, 0.0, 1.0, 24, -78, 340, -24)
	add_child(stamina)
	_heading("Horse Boost", 0.0, 1.0, 24, -112, 308, -80)
	var shoe := TextureRect.new()
	shoe.texture = Art.item(&"horseshoe")
	shoe.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shoe.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shoe.size = Vector2(46, 46)
	stamina.add_child(shoe)
	var back := Panel.new()
	back.add_theme_stylebox_override(&"panel", _style(Color(0, 0, 0, 0.6), Color(1, 1, 1, 0.5), 2, 0, 12))
	back.position = Vector2(56, 10)
	back.size = Vector2(228, 26)
	stamina.add_child(back)
	_stamina_style = _style(Color(0.4, 0.85, 0.45), Color.TRANSPARENT, 0, 0, 9)
	_stamina_fill = Panel.new()
	_stamina_fill.add_theme_stylebox_override(&"panel", _stamina_style)
	_stamina_fill.position = Vector2(60, 14)
	_stamina_fill.size = Vector2(220, 18)
	stamina.add_child(_stamina_fill)
	_stamina_note = _label(18, stamina)
	_stamina_note.position = Vector2(60, 36)

	_bag = HBoxContainer.new()
	_bag.alignment = BoxContainer.ALIGNMENT_CENTER
	_bag.add_theme_constant_override(&"separation", 10)
	_place(_bag, 0.5, 1.0, -290, -140, 290, -14)
	add_child(_bag)
	_heading("Items in my bag", 0.5, 1.0, -290, -172, 290, -140)

	_hint = _label(16)
	_hint.modulate = Color(1, 1, 1, 0.75)
	_place(_hint, 0.0, 1.0, 24, -172, 900, -146)
	# On a gamepad the controls are a picture of the buttons instead.
	_pad_hint = PadHint.new()
	_place(_pad_hint, 1.0, 1.0, -20 - MAP_WIDTH, -150, -20, -20)
	_pad_title = _heading("Controls", 1.0, 1.0, -20 - MAP_WIDTH, -184, -20, -152)  # bottom-right
	add_child(_pad_hint)

	_build_banner()
	_build_card()
	_build_pause()

	Events.call_list_changed.connect(_rebuild_calls)
	Events.bag_changed.connect(_on_bag_changed)
	Events.home_call_started.connect(_on_home_call)
	Events.patient_treated.connect(_on_treated)
	Events.hint_shown.connect(_on_hint)
	Events.message.connect(_say)
	Events.item_picked.connect(_on_item_picked)
	Events.run_finished.connect(_on_finished)
	_rebuild_calls()
	_rebuild_bag()


func _process(_dt: float) -> void:
	if GameState.level != null:
		_update_progress()
	if sleigh != null:
		var share := sleigh.stamina / sleigh.stamina_max
		_stamina_fill.size.x = maxf(220.0 * share, 1.0)
		_stamina_fill.visible = share > 0.02
		_stamina_style.bg_color = Color(0.9, 0.45, 0.2) if sleigh.tired else (Color(1.0, 0.85, 0.3) if sleigh.boosting else Color(0.4, 0.85, 0.45))
		_stamina_note.text = "Tired... catching her breath" if sleigh.tired else ""
	if Controls.using_gamepad:
		_hint.visible = false
		_pad_hint.visible = true
		_pad_title.visible = true
		_card_key.text = "press any button"
	else:
		_hint.visible = true
		_pad_hint.visible = false
		_pad_title.visible = false
		_hint.text = "W go   S brake / reverse   A D steer   Space boost   Shift drift   R camera   Esc pause"
		_card_key.text = "press Enter or Space"


## A story card closes on any gamepad face button, or Enter / Space, once
## its short guard has passed (so a button held while driving does not
## skip it). Done here rather than relying on the button's focus, which
## only answers to one button.
func _input(event: InputEvent) -> void:
	if not _card_open or _card_button.disabled or not event.is_pressed() or event.is_echo():
		return
	var close := false
	if event is InputEventJoypadButton:
		close = (event as InputEventJoypadButton).button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]
	elif event is InputEventKey:
		close = (event as InputEventKey).physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	if close:
		get_viewport().set_input_as_handled()
		_close_card()


func _unhandled_input(event: InputEvent) -> void:
	if _card_open or GameState.finished:
		return
	if event.is_action_pressed(&"pause"):
		_set_paused(not get_tree().paused)


# --- How many people have been helped --------------------------------------------------

## A plaque under the map: "Helped" and the count, over a row of everyone's
## faces. Faces are grey until that person is helped, then they light up in
## colour, smiling, with a pop and a bounce of the plaque.
func _build_progress() -> void:
	var top := MAP_TOP + MiniMap.height_for(MAP_WIDTH) + 8.0
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(holder, 1.0, 0.0, -20 - MAP_WIDTH, top, -20, top + 92)
	add_child(holder)
	_progress_panel = PanelContainer.new()
	_progress_panel.add_theme_stylebox_override(&"panel", _style(Color(NAVY, 0.88), GOLD, 3, 8, 16))
	_progress_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(_progress_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 2)
	_progress_panel.add_child(column)
	var heading := HBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override(&"separation", 10)
	column.add_child(heading)
	var word := _label(22, heading)
	word.text = "People Helped"
	word.add_theme_color_override(&"font_color", GOLD)
	_progress = _label(22, heading)
	_progress.add_theme_color_override(&"font_color", Color.WHITE)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 3)
	column.add_child(row)

	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(vec3(g * 0.75 + 0.1), c.a * 0.8);
}"""
	_grey = ShaderMaterial.new()
	_grey.shader = shader
	if GameState.level == null:
		return
	for patient in GameState.level.patients:
		var face := TextureRect.new()
		face.texture = Art.head(patient.id, false)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.custom_minimum_size = Vector2(37, 37)
		face.pivot_offset = Vector2(18.5, 18.5)
		face.material = _grey
		face.tooltip_text = patient.display_name
		row.add_child(face)
		_faces[patient.id] = face
	_progress_panel.resized.connect(func() -> void: _progress_panel.pivot_offset = _progress_panel.size * 0.5)


func _update_progress() -> void:
	var helped := GameState.treated.size()
	if helped == _shown_helped:
		return
	var first := _shown_helped < 0
	_shown_helped = helped
	_progress.text = "%d of %d" % [helped, _faces.size()]
	var newest: TextureRect = null
	for patient in GameState.level.patients:
		var face: TextureRect = _faces.get(patient.id)
		if face == null:
			continue
		var done := GameState.treated.has(patient.id)
		if done and face.material != null:
			newest = face
		face.texture = Art.head(patient.id, done)
		face.material = null if done else _grey
	if first or newest == null:
		return
	# Their face lights up with a pop, and the plaque gives a little bounce.
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(newest, "scale", Vector2.ONE, 0.6).from(Vector2(2.2, 2.2)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_progress_panel, "scale", Vector2.ONE, 0.45).from(Vector2(1.1, 1.1)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Pause ----------------------------------------------------------------------------

func _build_pause() -> void:
	_pause_root = Control.new()
	_pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.visible = false
	add_child(_pause_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", _style(Color(NAVY, 0.96), GOLD, 4, 36, 18))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 18)
	panel.add_child(box)
	var title := _label(52, box)
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_resume = _button("Keep going", box)
	_pause_resume.pressed.connect(_set_paused.bind(false))
	var again := _button("Start the night again", box)
	again.pressed.connect(func() -> void: Events.restart_requested.emit())


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	_pause_root.visible = paused
	if paused:
		_pause_resume.grab_focus()


# --- The doctor's list and the bag -----------------------------------------------

## The list is the doctor's memory: someone goes on it once they have been
## met, with what they need, and comes off it when they are helped.
func _rebuild_calls() -> void:
	for child in _calls.get_children():
		child.queue_free()
	if GameState.home_call_active:
		_calls.add_child(_call_panel("Go Home!", Art.item(&"home"), Color(1.0, 0.6, 0.35), []))
		return
	for patient in GameState.active_calls:
		if GameState.met.has(patient.id):
			_calls.add_child(_call_panel(patient.display_name, Art.head(patient.id, false), patient.color, patient.required_items))


func _call_panel(title: String, picture: Texture2D, color: Color, needs: Array[ItemData]) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", _style(Color(NAVY, 0.78), Color(1, 1, 1, 0.2), 2, 6, 14))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	panel.add_child(row)
	row.add_child(_picture(picture, 48.0, title.substr(0, 1), color))
	var name_label := _label(22, row)
	name_label.text = title
	name_label.custom_minimum_size.x = 150
	# Each needed item, ringed in green once it is in the bag.
	var left: Array[ItemData] = GameState.bag.duplicate()
	for item in needs:
		var have := left.has(item)
		if have:
			left.erase(item)
		row.add_child(_item_tile(item, 40.0, have, false))
	return panel


func _on_bag_changed() -> void:
	_rebuild_bag()
	_rebuild_calls()


func _rebuild_bag() -> void:
	for child in _bag.get_children():
		child.queue_free()
	var slots := GameState.level.bag_slots if GameState.level != null else 4
	for i in slots:
		_bag.add_child(_item_tile(GameState.bag[i] if i < GameState.bag.size() else null, 60.0, false, true, true))


## A slot with an item's picture in it (and its name under, if `named`).
## A null item is an empty slot.
## gold: the bag's slots, edged in gold like the map and the other plaques.
func _item_tile(item: ItemData, px: float, ticked: bool, named: bool, gold := false) -> PanelContainer:
	var panel := PanelContainer.new()
	var border := Color(0.45, 1.0, 0.5) if ticked else (GOLD if gold else Color(1, 1, 1, 0.25))
	panel.add_theme_stylebox_override(&"panel", _style(Color(0, 0, 0, 0.45), border, 3 if ticked or gold else 2, 5, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 0)
	panel.add_child(box)
	if item == null:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(px + 44.0 if named else px, px + 38.0 if named else px)
		box.add_child(gap)
		return panel
	box.add_child(_picture(Art.item(item.id), px, item.display_name.substr(0, 1), item.color))
	if named:
		# Long names ("Peppermint Tonic") wrap onto a second line rather than
		# being cut off; the caption always keeps room for two lines so the
		# slots stay the same size.
		var caption := _label(15, box)
		caption.text = item.display_name
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.add_theme_constant_override(&"line_spacing", -4)
		caption.custom_minimum_size = Vector2(px + 44.0, 38.0)
	return panel


## A picture at a fixed size, or a coloured tile with a letter if there is none.
func _picture(picture: Texture2D, px: float, letter: String, color: Color) -> Control:
	if picture != null:
		var rect := TextureRect.new()
		rect.texture = picture
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.custom_minimum_size = Vector2(px, px)
		rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		return rect
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(px, px)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override(&"panel", _style(color, color.darkened(0.35), 2, 0, 8))
	var label := Label.new()
	label.text = letter
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", int(px * 0.5))
	label.add_theme_color_override(&"font_color", Color.BLACK if color.get_luminance() > 0.45 else Color.WHITE)
	panel.add_child(label)
	return panel


# --- Story cards ----------------------------------------------------------------------

func _build_card() -> void:
	_card_root = Control.new()
	_card_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_root.visible = false
	add_child(_card_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_root.add_child(center)
	_card_style = _style(Color(NAVY, 0.97), GOLD, 5, 30, 22)
	_card_panel = PanelContainer.new()
	_card_panel.add_theme_stylebox_override(&"panel", _card_style)
	center.add_child(_card_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 20)
	_card_panel.add_child(column)

	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 28)
	column.add_child(row)
	_card_picture = TextureRect.new()
	_card_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card_picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_card_picture)
	var words := VBoxContainer.new()
	words.custom_minimum_size.x = 600
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override(&"separation", 14)
	row.add_child(words)
	_card_title = _label(46, words)
	_card_title.add_theme_color_override(&"font_color", GOLD)
	_card_gave = _label(30, words)
	_card_gave.add_theme_color_override(&"font_color", Color(1.0, 0.93, 0.75))
	_card_gave.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text = _label(28, words)
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_speech = PanelContainer.new()
	_card_speech.add_theme_stylebox_override(&"panel", _style(Color(1.0, 0.98, 0.92), Color(0.1, 0.12, 0.25), 3, 16, 18))
	words.add_child(_card_speech)
	_card_speech_label = Label.new()
	_card_speech_label.add_theme_font_size_override(&"font_size", 30)
	_card_speech_label.add_theme_color_override(&"font_color", Color(0.1, 0.12, 0.25))
	_card_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_speech.add_child(_card_speech_label)
	_card_needs = HBoxContainer.new()
	_card_needs.add_theme_constant_override(&"separation", 10)
	words.add_child(_card_needs)
	_card_bonus = _label(28, words)
	_card_bonus.add_theme_color_override(&"font_color", Color(0.6, 1.0, 0.65))
	_card_bonus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_faces = HBoxContainer.new()
	_card_faces.add_theme_constant_override(&"separation", 4)
	words.add_child(_card_faces)

	var foot := VBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 4)
	column.add_child(foot)
	_card_button = _button("OK", foot)
	_card_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_card_button.custom_minimum_size = Vector2(280, 64)
	_card_button.pressed.connect(_close_card)
	_card_key = _label(16, foot)
	_card_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_key.modulate = Color(1, 1, 1, 0.7)


## Queue a card. Keys: title, color, picture (Texture2D), big (bool: the
## picture is a full illustration), text, speech, needs (Array[ItemData]),
## bonus, faces (Array[Texture2D]), button, again (bool: the button
## restarts the night).
func _enqueue(card: Dictionary) -> void:
	if auto_dismiss:
		_show_banner(card.get("banner", {}))
		return
	_card_queue.append(card)
	if not _card_open:
		_open_next()


func _open_next() -> void:
	var card: Dictionary = _card_queue.pop_front()
	var color: Color = card.get("color", GOLD)
	_card_style.border_color = color.lightened(0.25)
	var picture: Texture2D = card.get("picture")
	_card_picture.texture = picture
	_card_picture.visible = picture != null
	if card.get("big", false):
		_card_picture.custom_minimum_size = Vector2(480, 360)
	elif picture != null and picture.get_width() < picture.get_height() * 0.8:
		_card_picture.custom_minimum_size = Vector2(250, 420)  # a whole standing figure
	else:
		_card_picture.custom_minimum_size = Vector2(280, 280)
	_card_title.text = card.get("title", "")
	_card_title.visible = _card_title.text != ""
	_card_gave.text = card.get("gave_text", "")
	_card_gave.visible = _card_gave.text != ""
	_card_text.text = card.get("text", "")
	_card_text.visible = _card_text.text != ""
	_card_speech_label.text = card.get("speech", "")
	_card_speech.visible = _card_speech_label.text != ""
	for child in _card_needs.get_children():
		child.queue_free()
	var needs: Array = card.get("needs", [])
	_card_needs.visible = not needs.is_empty()
	if not needs.is_empty():
		var lead := _label(24, _card_needs)
		lead.text = "Needs:"
		var left: Array[ItemData] = GameState.bag.duplicate()
		for item: ItemData in needs:
			var have := left.has(item)
			if have:
				left.erase(item)
			_card_needs.add_child(_item_tile(item, 64.0, have, true))
	_card_bonus.text = card.get("bonus", "")
	_card_bonus.visible = _card_bonus.text != ""
	for child in _card_faces.get_children():
		child.queue_free()
	var faces: Array = card.get("faces", [])
	_card_faces.visible = not faces.is_empty()
	for face: Texture2D in faces:
		_card_faces.add_child(_picture(face, 68.0, "", GOLD))
	_card_button.text = card.get("button", "OK")
	_card_again = card.get("again", false)
	_banner_next = card.get("banner", {})
	_banner.visible = false

	_card_open = true
	_card_root.visible = true
	_pause_root.visible = false
	get_tree().paused = true
	_card_panel.modulate.a = 0.0
	create_tween().tween_property(_card_panel, "modulate:a", 1.0, 0.18)
	_card_button.disabled = true
	get_tree().create_timer(CARD_GUARD_SECONDS).timeout.connect(_arm_card)
	_clear_fly()
	var given: Array = card.get("gave", [])
	if not given.is_empty():
		_fly_given.call_deferred(given)  # once the card is laid out


func _arm_card() -> void:
	if _card_open:
		_card_button.disabled = false
		_card_button.grab_focus()


func _close_card() -> void:
	if not _card_open:
		return
	Sfx.play(&"card")
	if _card_again:
		Events.restart_requested.emit()
		return
	if not _card_queue.is_empty():
		_open_next()
		return
	_clear_fly()
	_card_open = false
	_card_root.visible = false
	get_tree().paused = false
	_show_banner(_banner_next)


# --- The big words on screen while driving ----------------------------------------------

func _build_banner() -> void:
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.anchor_right = 1.0
	center.offset_top = 120
	center.offset_bottom = 420
	add_child(center)
	_banner_style = _style(Color(NAVY, 0.72), GOLD, 4, 22, 26)
	_banner = PanelContainer.new()
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_theme_stylebox_override(&"panel", _banner_style)
	center.add_child(_banner)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	_banner.add_child(box)
	_banner_title = _label(66, box)
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.add_theme_color_override(&"font_color", GOLD)
	_banner_title.add_theme_constant_override(&"outline_size", 14)
	_banner_text = _label(44, box)
	_banner_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_text.custom_minimum_size.x = 700  # clear of the map in the top-right
	_banner_text.add_theme_constant_override(&"outline_size", 12)
	_banner.visible = false


## Big words in the middle of the screen, while the game carries on: what
## to do next, or what was just done. {"title", "text", "color"}; fades by
## itself after a few seconds.
func _show_banner(banner: Dictionary) -> void:
	if banner.is_empty():
		return
	_banner_title.text = banner.get("title", "")
	_banner_title.visible = _banner_title.text != ""
	_banner_text.text = banner.get("text", "")
	_banner_style.border_color = banner.get("color", GOLD)
	if _banner_tween != null:
		_banner_tween.kill()
	_banner.visible = true
	_banner.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)  # the clock stops with the game
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_interval(2.0)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.4)
	_banner_tween.tween_callback(_banner.hide)


## Picking something up is a moment: the screen flashes its colour, the
## item bursts up huge in the middle with its name, then flies to the bag.
func _on_item_picked(item: ItemData, _tick: int) -> void:
	var view := get_viewport().get_visible_rect().size
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	var flash := ColorRect.new()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(item.color.lightened(0.4), 0.45)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(flash)
	var px := 300.0
	var icon := _picture(Art.item(item.id), px, item.display_name.substr(0, 1), item.color)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = Vector2(px, px)
	icon.pivot_offset = Vector2(px, px) * 0.5
	icon.position = Vector2(view.x * 0.5 - px * 0.5, view.y * 0.4 - px * 0.5)
	icon.scale = Vector2(0.1, 0.1)
	layer.add_child(icon)
	var words := _label(84, layer)
	words.text = "%s!" % item.display_name
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_color_override(&"font_color", GOLD)
	words.add_theme_constant_override(&"outline_size", 18)
	words.size = Vector2(view.x, 110)
	words.position = Vector2(0, view.y * 0.4 + px * 0.5 - 10.0)
	var tween := layer.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tween.set_parallel(true)
	tween.tween_property(flash, "color:a", 0.0, 0.5)
	tween.tween_property(icon, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(icon, "rotation", 0.0, 0.45).from(-0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.set_parallel(false)
	tween.tween_interval(0.9)
	tween.set_parallel(true)
	# ...and into the bag.
	var slot := _bag.get_global_rect().get_center() - Vector2(px, px) * 0.5
	tween.tween_property(icon, "position", slot, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(icon, "scale", Vector2(0.2, 0.2), 0.4)
	tween.tween_property(words, "modulate:a", 0.0, 0.3)
	tween.set_parallel(false)
	tween.tween_callback(layer.queue_free)


func _say(title: String, text: String, color: Color) -> void:
	var drawn := Art.still(&"intro")
	_enqueue({"title": title, "text": text, "color": color, "big": drawn != null,
			"picture": drawn if drawn != null else _whole(&"doctor", true), "button": "Let's go!",
			"banner": {"text": "Find the people who need help!"}})


## Someone's whole standing figure for a card, or their face if they have none.
func _whole(id: StringName, happy: bool) -> Texture2D:
	var body := Art.body(id, happy)
	return body if body != null else Art.head(id, happy)


## What a person says while they still need something: who they are, what
## is wrong, and what would help.
func _before_card(patient: PatientData) -> Dictionary:
	_told[patient.id] = true
	var drawn := Art.card(patient.id, false)
	return {"title": "The %s needs help!" % patient.display_name, "color": patient.color,
			"picture": drawn if drawn != null else _whole(patient.id, false), "big": drawn != null,
			"text": patient.symptom_text, "speech": patient.hint_text, "needs": patient.required_items,
			"banner": {"text": _todo(patient), "color": patient.color.lightened(0.3)}}


## "Bring the Mother a warm blanket for her baby!" Written per person, or
## made from the list of what they need if nobody has written it.
func _todo(patient: PatientData) -> String:
	if patient.todo_text != "":
		return patient.todo_text
	var names: Array[String] = []
	for item in patient.required_items:
		names.append(item.display_name)
	return "Bring the %s: %s!" % [patient.display_name, " and ".join(names)]


func _on_hint(patient: PatientData) -> void:
	_enqueue(_before_card(patient))


func _on_treated(patient: PatientData, _tick: int) -> void:
	# Helped on the very first visit: still say what was wrong first.
	if not _told.has(patient.id):
		var before := _before_card(patient)
		before.erase("needs")
		_enqueue(before)
	var drawn := Art.card(patient.id, true)
	_enqueue({"title": "You helped the %s!" % patient.display_name, "color": patient.color,
			"picture": drawn if drawn != null else _whole(patient.id, true), "big": drawn != null,
			"gave_text": _gave_text(patient), "gave": patient.required_items,
			"text": patient.card_after_caption, "speech": patient.thank_you_text,
			"bonus": patient.world_change_text, "button": "Hooray!",
			"banner": {"title": "Person Helped!", "color": Color(0.5, 1.0, 0.55),
				"text": ("%s Hooray!" % patient.helped_text) if patient.helped_text != "" else "Hooray!"}})


## "You gave the Baker a pot of honey and some tissues."
func _gave_text(patient: PatientData) -> String:
	var parts: Array[String] = []
	for item in patient.required_items:
		parts.append(item.given_name if item.given_name != "" else "the " + item.display_name.to_lower())
	var list := parts[0] if parts.size() == 1 else ", ".join(parts.slice(0, parts.size() - 1)) + " and " + parts[-1]
	return "You gave the %s %s." % [patient.display_name, list]


## The given items rise out of the bag one after another and float slowly
## across to the person's face on the card, where each one pops in.
func _fly_given(items: Array) -> void:
	if not _card_open:
		return
	_clear_fly()
	_fly_layer = Control.new()
	_fly_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fly_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fly_layer)  # last child: above the card
	var slots := _bag.get_children()
	var px := 84.0
	for i in items.size():
		var item: ItemData = items[i]
		var from := _bag.get_global_rect().get_center()
		if i < slots.size():
			from = (slots[i] as Control).get_global_rect().get_center()
		var icon := _picture(Art.item(item.id), px, item.display_name.substr(0, 1), item.color)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.size = Vector2(px, px)
		icon.pivot_offset = Vector2(px, px) * 0.5
		icon.position = from - icon.pivot_offset
		icon.modulate.a = 0.0
		_fly_layer.add_child(icon)
		var start := icon.position
		# A gentle arc: up out of the bag, over, and down to the face. The
		# face is looked up as it flies, since the card is still settling
		# into place when the flight begins.
		var lift := Vector2(0, -220.0)
		var arc := func(t: float) -> void:
			var pic := _card_picture.get_global_rect()
			var end := Vector2(pic.get_center().x, pic.position.y + pic.size.y * 0.22) - icon.pivot_offset
			var a := start.lerp(start + lift, t)
			var b := (start + lift).lerp(end + lift * 0.5, t)
			var c := (end + lift * 0.5).lerp(end, t)
			icon.position = a.lerp(b, t).lerp(b.lerp(c, t), t)
		var tween := icon.create_tween()
		tween.tween_interval(0.35 + i * 0.6)
		tween.tween_property(icon, "modulate:a", 1.0, 0.2)
		tween.parallel().tween_property(icon, "scale", Vector2(1.15, 1.15), 0.2).from(Vector2(0.6, 0.6))
		tween.tween_method(arc, 0.0, 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.parallel().tween_property(icon, "rotation", 0.0, 1.6).from(-0.25)
		tween.tween_callback(_on_given_arrived)
		tween.tween_property(icon, "scale", Vector2(0.2, 0.2), 0.25).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(icon, "modulate:a", 0.0, 0.25)


## An item reaches the person: they give a little happy bounce.
func _on_given_arrived() -> void:
	Sfx.play(&"pickup", -8.0, 1.25)
	_card_picture.pivot_offset = _card_picture.size * 0.5
	var tween := _card_picture.create_tween()
	tween.tween_property(_card_picture, "scale", Vector2.ONE, 0.4).from(Vector2(1.08, 1.08)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _clear_fly() -> void:
	if _fly_layer != null:
		_fly_layer.queue_free()
		_fly_layer = null


func _on_home_call(_tick: int) -> void:
	var drawn := Art.still(&"home_before")
	_enqueue({"title": "Time to go home!", "color": Color(1.0, 0.6, 0.35), "big": drawn != null,
			"picture": drawn if drawn != null else Art.item(&"home"),
			"text": "Everyone is feeling better! Your family is waiting for you.", "button": "Let's go!",
			"banner": {"title": "Everyone is helped!", "text": "Now drive home!", "color": Color(1.0, 0.6, 0.35)}})


func _on_finished(_tick: int) -> void:
	if not auto_dismiss:
		show_celebration()


## The winning screen (scenes/ui/celebration.gd). Public so a dev
## screenshot can put it up.
func show_celebration() -> void:
	_card_queue.clear()
	_card_root.visible = false
	_card_open = false
	_banner.visible = false
	_pause_root.visible = false
	var party := Celebration.new()
	party.finish_seconds = float(GameState.finish_tick) / Engine.physics_ticks_per_second
	add_child(party)


## For screenshots: put up someone's card ("before" or "after") right now.
func preview_card(patient: PatientData, after: bool) -> void:
	auto_dismiss = false
	if after:
		_told[patient.id] = true
		_on_treated(patient, 0)
	else:
		_on_hint(patient)


# --- Small builders -------------------------------------------------------------------

## A gold title over one of the HUD's panels ("Town Map", "Controls"...).
func _heading(words: String, ax: float, ay: float, left: float, top: float, right: float, bottom: float) -> Label:
	var l := _label(22)
	l.text = words
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.add_theme_color_override(&"font_color", GOLD)
	l.add_theme_constant_override(&"outline_size", 8)
	_place(l, ax, ay, left, top, right, bottom)
	return l


func _label(font_size: int, parent: Node = self) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_outline_color", Color.BLACK)
	l.add_theme_constant_override(&"outline_size", 6)
	parent.add_child(l)
	return l


## A big friendly button: gold, brighter when it has the focus.
func _button(text: String, parent: Node) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 64)
	b.add_theme_font_size_override(&"font_size", 30)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_disabled_color"]:
		b.add_theme_color_override(state, Color(0.1, 0.12, 0.25))
	b.add_theme_stylebox_override(&"normal", _style(Color(0.95, 0.78, 0.35), Color(0.1, 0.12, 0.25), 3, 10, 16))
	b.add_theme_stylebox_override(&"hover", _style(Color(1.0, 0.9, 0.5), Color.WHITE, 4, 10, 16))
	b.add_theme_stylebox_override(&"focus", _style(Color(1.0, 0.9, 0.5), Color.WHITE, 4, 10, 16))
	b.add_theme_stylebox_override(&"pressed", _style(Color(0.85, 0.65, 0.25), Color.WHITE, 4, 10, 16))
	b.add_theme_stylebox_override(&"disabled", _style(Color(0.6, 0.55, 0.45), Color(0.1, 0.12, 0.25), 3, 10, 16))
	parent.add_child(b)
	return b


## Pin a control to a point of the screen (0..1 each way) with pixel offsets.
func _place(control: Control, anchor_x: float, anchor_y: float, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = anchor_x
	control.anchor_right = anchor_x
	control.anchor_top = anchor_y
	control.anchor_bottom = anchor_y
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom


func _style(bg: Color, border: Color, border_width: int = 3, margin: int = 10, radius: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s
