extends Node
## Sound hook. Sfx.play(&"pickup") plays res://audio/sfx/pickup.(ogg|wav|mp3)
## if that file exists and is silent otherwise, so the game runs with no audio
## files at all and adding a sound is just dropping a file in the folder.

const FOLDER := "res://audio/sfx/"
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]

var _streams: Dictionary = {}  ## id -> AudioStream, or null if there is no file


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.item_picked.connect(func(_i: ItemData, _t: int) -> void: play(&"pickup"))
	Events.patient_treated.connect(func(_p: PatientData, _t: int) -> void: play(&"treated"))
	Events.world_changed.connect(func(_id: StringName, _t: int) -> void: play(&"world_change"))
	Events.hint_shown.connect(func(_p: PatientData) -> void: play(&"hint"))
	Events.run_finished.connect(func(_t: int) -> void: play(&"home"))


func play(id: StringName) -> void:
	if not _streams.has(id):
		_streams[id] = _find(id)
	var stream: AudioStream = _streams[id]
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func _find(id: StringName) -> AudioStream:
	for ext in EXTENSIONS:
		var path := "%s%s.%s" % [FOLDER, id, ext]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null
