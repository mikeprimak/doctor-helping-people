class_name Hud
extends CanvasLayer
## The in-game screen: the people met so far and what they need, the bag,
## how many have been helped, stamina, speech lines, corner story cards,
## pause and the ending. No clock and no score. It only listens to Events
## and reads GameState; no game rules live here.
## Icons and card art are placeholders (coloured chips) until art exists.

const CARD_SECONDS := 5.0
const SPEECH_SECONDS := 5.0

var sleigh: Sleigh

var _calls: VBoxContainer
var _bag: HBoxContainer
var _progress: Label
var _stamina_fill: ColorRect
var _stamina_note: Label
var _speech: PanelContainer
var _speech_label: Label
var _speech_style: StyleBoxFlat
var _speech_left := 0.0
var _card: PanelContainer
var _card_style: StyleBoxFlat
var _card_image: TextureRect
var _card_title: Label
var _card_text: Label
var _card_left := 0.0
var _card_queue: Array[Dictionary] = []
var _hint: Label
var _paused: Label
var _results: PanelContainer
var _results_text: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_calls = VBoxContainer.new()
	_calls.position = Vector2(20, 20)
	_calls.add_theme_constant_override(&"separation", 6)
	add_child(_calls)

	_progress = _label(30)
	_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_progress.add_theme_color_override(&"font_color", Color(1.0, 0.88, 0.5))
	_place(_progress, 1.0, 0.0, -420, 16, -24, 60)

	# Stamina, bottom-left.
	var stamina := Control.new()
	_place(stamina, 0.0, 1.0, 24, -70, 300, -24)
	add_child(stamina)
	var stamina_title := _label(20, stamina)
	stamina_title.text = "Horse"
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.6)
	back.position = Vector2(70, 4)
	back.size = Vector2(204, 22)
	stamina.add_child(back)
	_stamina_fill = ColorRect.new()
	_stamina_fill.position = Vector2(72, 6)
	_stamina_fill.size = Vector2(200, 18)
	stamina.add_child(_stamina_fill)
	_stamina_note = _label(18, stamina)
	_stamina_note.position = Vector2(72, 28)

	_bag = HBoxContainer.new()
	_bag.alignment = BoxContainer.ALIGNMENT_CENTER
	_bag.add_theme_constant_override(&"separation", 10)
	_place(_bag, 0.5, 1.0, -220, -96, 220, -22)
	add_child(_bag)

	_speech_style = _style(Color(0.08, 0.1, 0.2, 0.88), Color(1.0, 0.85, 0.4))
	_speech = PanelContainer.new()
	_speech.add_theme_stylebox_override(&"panel", _speech_style)
	_place(_speech, 0.5, 0.0, -430, 18, 430, 110)
	add_child(_speech)
	_speech_label = _label(28, _speech)
	_speech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.visible = false

	# The corner story card.
	_card_style = _style(Color(0.1, 0.12, 0.24, 0.92), Color(1.0, 0.85, 0.4))
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override(&"panel", _card_style)
	_place(_card, 1.0, 1.0, -400, -330, -24, -110)
	add_child(_card)
	var card_box := VBoxContainer.new()
	_card.add_child(card_box)
	_card_image = TextureRect.new()
	_card_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card_image.custom_minimum_size = Vector2(0, 110)
	_card_image.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_box.add_child(_card_image)
	_card_title = _label(26, card_box)
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_text = _label(20, card_box)
	_card_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card.visible = false

	_hint = _label(16)
	_hint.modulate = Color(1, 1, 1, 0.75)
	_place(_hint, 0.0, 1.0, 24, -112, 900, -86)

	_paused = _label(52)
	_paused.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_paused.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(_paused, 0.5, 0.5, -500, -120, 500, 120)
	_paused.visible = false

	_results = PanelContainer.new()
	_results.add_theme_stylebox_override(&"panel", _style(Color(0.08, 0.1, 0.2, 0.94), Color(1.0, 0.85, 0.4)))
	_place(_results, 0.5, 0.5, -380, -180, 380, 180)
	add_child(_results)
	_results_text = _label(32, _results)
	_results_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_results.visible = false

	Events.call_list_changed.connect(_rebuild_calls)
	Events.bag_changed.connect(_on_bag_changed)
	Events.patient_met.connect(_on_met)
	Events.home_call_started.connect(_on_home_call)
	Events.patient_treated.connect(_on_treated)
	Events.hint_shown.connect(_on_hint)
	Events.message.connect(_say)
	Events.run_finished.connect(_on_finished)
	_rebuild_calls()
	_rebuild_bag()


func _process(dt: float) -> void:
	if GameState.level != null:
		_progress.text = "Helped  %d of %d" % [GameState.treated.size(), GameState.level.patients.size()]
	if sleigh != null:
		var share := sleigh.stamina / sleigh.stamina_max
		_stamina_fill.size.x = 200.0 * share
		_stamina_fill.color = Color(0.9, 0.45, 0.2) if sleigh.tired else (Color(1.0, 0.85, 0.3) if sleigh.boosting else Color(0.4, 0.85, 0.45))
		_stamina_note.text = "Tired... catching her breath" if sleigh.tired else ""
	if Controls.using_gamepad:
		_hint.text = "X go   A brake / reverse   D-pad or stick steer   B boost   RB or Y drift   Start pause"
	else:
		_hint.text = "W go   S brake / reverse   A D steer   Space boost   Shift drift   R camera   Esc pause"
	if get_tree().paused:
		return
	if _speech_left > 0.0:
		_speech_left -= dt
		_speech.visible = _speech_left > 0.0
	if _card_left > 0.0:
		# Cards waiting behind this one hurry it along.
		_card_left -= dt * (2.0 if not _card_queue.is_empty() else 1.0)
		if _card_left <= 0.0:
			_card.visible = false
	elif not _card_queue.is_empty():
		_show_card(_card_queue.pop_front())


func _unhandled_input(event: InputEvent) -> void:
	if GameState.finished:
		if event.is_action_pressed(&"confirm"):
			Events.restart_requested.emit()
		return
	if event.is_action_pressed(&"pause"):
		_set_paused(not get_tree().paused)
	elif get_tree().paused:
		if event.is_action_pressed(&"confirm"):
			_set_paused(false)
		elif event.is_action_pressed(&"back"):
			Events.restart_requested.emit()


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	_paused.visible = paused
	if Controls.using_gamepad:
		_paused.text = "PAUSED\nStart: keep going      B: start the night again"
	else:
		_paused.text = "PAUSED\nEsc: keep going      Backspace: start the night again"


# --- The doctor's list and the bag -----------------------------------------------

## The list is the doctor's memory: someone goes on it once they have been
## met, with what they need, and comes off it when they are helped.
func _rebuild_calls() -> void:
	for child in _calls.get_children():
		child.queue_free()
	if GameState.home_call_active:
		_calls.add_child(_call_panel("Go Home!", Color(1.0, 0.6, 0.35), []))
		return
	for patient in GameState.active_calls:
		if GameState.met.has(patient.id):
			_calls.add_child(_call_panel(patient.display_name, patient.color, patient.required_items))


func _call_panel(title: String, color: Color, needs: Array[ItemData]) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", _style(Color(0.08, 0.1, 0.2, 0.7), Color(1, 1, 1, 0.15), 1, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	panel.add_child(row)
	row.add_child(_chip(title.substr(0, 1), color, Vector2(38, 38), 22, false))
	var name_label := _label(19, row)
	name_label.text = title
	# Each needed item, ticked off (bright outline) once it is in the bag.
	var left: Array[ItemData] = GameState.bag.duplicate()
	for item in needs:
		var have := left.has(item)
		if have:
			left.erase(item)
		row.add_child(_chip(item.display_name, item.color, Vector2(0, 30), 15, have))
	return panel


func _on_bag_changed() -> void:
	_rebuild_bag()
	_rebuild_calls()


func _rebuild_bag() -> void:
	for child in _bag.get_children():
		child.queue_free()
	var slots := GameState.level.bag_slots if GameState.level != null else 4
	for i in slots:
		if i < GameState.bag.size():
			var item := GameState.bag[i]
			_bag.add_child(_chip(item.display_name, item.color, Vector2(100, 66), 17, false))
		else:
			_bag.add_child(_chip("", Color(0, 0, 0, 0.45), Vector2(100, 66), 17, false))


## A rounded coloured tile with a word on it: the stand-in for an icon.
func _chip(text: String, color: Color, min_size: Vector2, font_size: int, ticked: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = min_size
	var border := Color(0.5, 1.0, 0.55) if ticked else color.darkened(0.35)
	panel.add_theme_stylebox_override(&"panel", _style(color, border, 3 if ticked else 2, 6))
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", Color.BLACK if color.get_luminance() > 0.45 else Color.WHITE)
	panel.add_child(label)
	return panel


# --- Speech, cards, the ending --------------------------------------------------------

func _say(title: String, text: String, color: Color) -> void:
	_speech_label.text = text if title == "" else "%s:  %s" % [title, text]
	_speech_style.border_color = color
	_speech.visible = true
	_speech_left = SPEECH_SECONDS


func _on_hint(patient: PatientData) -> void:
	_say(patient.display_name, patient.hint_text, patient.color.lightened(0.3))


## Meeting someone for the first time shows their "before" card.
func _on_met(patient: PatientData, _tick: int) -> void:
	_card_queue.append({"title": patient.display_name, "text": patient.symptom_text, "color": patient.color,
			"image": patient.card_before, "path": "res://art/cards/%s_before.png" % patient.id})


func _on_home_call(_tick: int) -> void:
	_say("", "Everyone is feeling better! Time to go home.", Color(1.0, 0.6, 0.35))
	_card_queue.append({"title": "Time to go home!", "text": "Your family is waiting!",
			"color": Color(1.0, 0.6, 0.35), "image": null, "path": "res://art/cards/home_before.png"})


func _on_treated(patient: PatientData, _tick: int) -> void:
	_say(patient.display_name, patient.thank_you_text, Color(0.5, 1.0, 0.55))
	_card_queue.append({"title": patient.display_name, "text": patient.card_after_caption, "color": patient.color,
			"image": patient.card_after, "path": "res://art/cards/%s_after.png" % patient.id})


## Shows a story card in the corner. With no art it is a coloured panel with
## the name and caption; drop a PNG at the card's path and it appears.
func _show_card(card: Dictionary) -> void:
	var image: Texture2D = card["image"]
	var path: String = card["path"]
	if image == null and ResourceLoader.exists(path):
		image = load(path) as Texture2D
	_card_image.texture = image
	_card_image.visible = image != null
	var color: Color = card["color"]
	_card_style.bg_color = Color(color.darkened(0.55), 0.94)
	_card_style.border_color = color.lightened(0.2)
	_card_title.text = card["title"]
	_card_text.text = card["text"]
	_card.visible = true
	_card_left = CARD_SECONDS


func _on_finished(_tick: int) -> void:
	var again := "A: play again" if Controls.using_gamepad else "Enter: play again"
	_results_text.text = "You helped everyone!\n\nHome for Christmas.\nMerry Christmas, Doctor!\n\n%s" % again
	_results.visible = true
	_card.visible = false
	_speech.visible = false


# --- Small builders -------------------------------------------------------------------

func _label(font_size: int, parent: Node = self) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_outline_color", Color.BLACK)
	l.add_theme_constant_override(&"outline_size", 6)
	parent.add_child(l)
	return l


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


func _style(bg: Color, border: Color, border_width: int = 3, margin: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(margin)
	return s
