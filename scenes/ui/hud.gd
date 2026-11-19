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

var sleigh: Sleigh
var town: Town
## Dev runs set this: cards are dropped instead of stopping the night.
var auto_dismiss := false

var _calls: VBoxContainer
var _bag: HBoxContainer
var _progress: Label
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
	_place(_map, 1.0, 0.0, -364, 18, -20, 234)
	add_child(_map)
	_progress = _label(28)
	_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_progress.add_theme_color_override(&"font_color", GOLD)
	_place(_progress, 1.0, 0.0, -420, 238, -24, 280)

	# The horse's energy, bottom-left.
	var stamina := Control.new()
	_place(stamina, 0.0, 1.0, 24, -78, 340, -24)
	add_child(stamina)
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
	_place(_bag, 0.5, 1.0, -230, -124, 230, -18)
	add_child(_bag)

	_hint = _label(16)
	_hint.modulate = Color(1, 1, 1, 0.75)
	_place(_hint, 0.0, 1.0, 24, -152, 900, -126)

	_build_card()
	_build_pause()

	Events.call_list_changed.connect(_rebuild_calls)
	Events.bag_changed.connect(_on_bag_changed)
	Events.home_call_started.connect(_on_home_call)
	Events.patient_treated.connect(_on_treated)
	Events.hint_shown.connect(_on_hint)
	Events.message.connect(_say)
	Events.run_finished.connect(_on_finished)
	_rebuild_calls()
	_rebuild_bag()


func _process(_dt: float) -> void:
	if GameState.level != null:
		_progress.text = "Helped  %d of %d" % [GameState.treated.size(), GameState.level.patients.size()]
	if sleigh != null:
		var share := sleigh.stamina / sleigh.stamina_max
		_stamina_fill.size.x = maxf(220.0 * share, 1.0)
		_stamina_fill.visible = share > 0.02
		_stamina_style.bg_color = Color(0.9, 0.45, 0.2) if sleigh.tired else (Color(1.0, 0.85, 0.3) if sleigh.boosting else Color(0.4, 0.85, 0.45))
		_stamina_note.text = "Tired... catching her breath" if sleigh.tired else ""
	if Controls.using_gamepad:
		_hint.text = "X go   A brake / reverse   D-pad or stick steer   B boost   RB or Y drift   Start pause"
		_card_key.text = "press A"
	else:
		_hint.text = "W go   S brake / reverse   A D steer   Space boost   Shift drift   R camera   Esc pause"
		_card_key.text = "press Enter or Space"


func _unhandled_input(event: InputEvent) -> void:
	if _card_open or GameState.finished:
		return
	if event.is_action_pressed(&"pause"):
		_set_paused(not get_tree().paused)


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
		_bag.add_child(_item_tile(GameState.bag[i] if i < GameState.bag.size() else null, 60.0, false, true))


## A slot with an item's picture in it (and its name under, if `named`).
## A null item is an empty slot.
func _item_tile(item: ItemData, px: float, ticked: bool, named: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	var border := Color(0.45, 1.0, 0.5) if ticked else Color(1, 1, 1, 0.25)
	panel.add_theme_stylebox_override(&"panel", _style(Color(0, 0, 0, 0.45), border, 3 if ticked else 2, 5, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 0)
	panel.add_child(box)
	if item == null:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(px + 30.0 if named else px, px + 22.0 if named else px)
		box.add_child(gap)
		return panel
	box.add_child(_picture(Art.item(item.id), px, item.display_name.substr(0, 1), item.color))
	if named:
		var caption := _label(15, box)
		caption.text = item.display_name
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.custom_minimum_size = Vector2(px + 30.0, 22.0)
		caption.clip_text = true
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
	_card_picture.custom_minimum_size = Vector2(480, 360) if card.get("big", false) else Vector2(280, 280)
	_card_title.text = card.get("title", "")
	_card_title.visible = _card_title.text != ""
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

	_card_open = true
	_card_root.visible = true
	_pause_root.visible = false
	get_tree().paused = true
	_card_panel.modulate.a = 0.0
	create_tween().tween_property(_card_panel, "modulate:a", 1.0, 0.18)
	_card_button.disabled = true
	get_tree().create_timer(CARD_GUARD_SECONDS).timeout.connect(_arm_card)


func _arm_card() -> void:
	if _card_open:
		_card_button.disabled = false
		_card_button.grab_focus()


func _close_card() -> void:
	if not _card_open:
		return
	if _card_again:
		Events.restart_requested.emit()
		return
	if not _card_queue.is_empty():
		_open_next()
		return
	_card_open = false
	_card_root.visible = false
	get_tree().paused = false


func _say(title: String, text: String, color: Color) -> void:
	var drawn := Art.still(&"intro")
	_enqueue({"title": title, "text": text, "color": color, "big": drawn != null,
			"picture": drawn if drawn != null else Art.head(&"doctor", true), "button": "Let's go!"})


## What a person says while they still need something: who they are, what
## is wrong, and what would help.
func _before_card(patient: PatientData) -> Dictionary:
	_told[patient.id] = true
	var drawn := Art.card(patient.id, false)
	return {"title": patient.display_name, "color": patient.color,
			"picture": drawn if drawn != null else Art.head(patient.id, false), "big": drawn != null,
			"text": patient.symptom_text, "speech": patient.hint_text, "needs": patient.required_items}


func _on_hint(patient: PatientData) -> void:
	_enqueue(_before_card(patient))


func _on_treated(patient: PatientData, _tick: int) -> void:
	# Helped on the very first visit: still say what was wrong first.
	if not _told.has(patient.id):
		var before := _before_card(patient)
		before.erase("needs")
		_enqueue(before)
	var drawn := Art.card(patient.id, true)
	_enqueue({"title": patient.display_name, "color": patient.color,
			"picture": drawn if drawn != null else Art.head(patient.id, true), "big": drawn != null,
			"text": patient.card_after_caption, "speech": patient.thank_you_text,
			"bonus": patient.world_change_text, "button": "Hooray!"})


func _on_home_call(_tick: int) -> void:
	var drawn := Art.still(&"home_before")
	_enqueue({"title": "Time to go home!", "color": Color(1.0, 0.6, 0.35), "big": drawn != null,
			"picture": drawn if drawn != null else Art.item(&"home"),
			"text": "Everyone is feeling better! Your family is waiting for you.", "button": "Let's go!"})


func _on_finished(_tick: int) -> void:
	var faces: Array[Texture2D] = []
	for patient in GameState.level.patients:
		var face := Art.head(patient.id, true)
		if face != null:
			faces.append(face)
	var drawn := Art.still(&"ending")
	_enqueue({"title": "Merry Christmas, Doctor!", "color": GOLD, "big": drawn != null,
			"picture": drawn if drawn != null else Art.head(&"doctor", true),
			"text": "You helped everyone, and you are home for Christmas.", "faces": faces,
			"button": "Play again", "again": true})


## For screenshots: put up someone's card ("before" or "after") right now.
func preview_card(patient: PatientData, after: bool) -> void:
	auto_dismiss = false
	if after:
		_told[patient.id] = true
		_on_treated(patient, 0)
	else:
		_on_hint(patient)


# --- Small builders -------------------------------------------------------------------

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
