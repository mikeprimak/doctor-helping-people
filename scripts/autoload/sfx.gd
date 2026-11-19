extends Node
## Sound hook. Sfx.play(&"pickup") plays res://audio/sfx/pickup.(ogg|wav|mp3)
## if that file exists and is silent otherwise, so the game runs with no audio
## files at all and adding a sound is just dropping a file in the folder.

const FOLDER := "res://audio/sfx/"
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]

## Loudness per sound, in dB, so the recordings sit together.
const VOLUME := {
	&"card": 8.0,  ## a soft pop as a card is closed
	&"pickup": -2.0,
	&"treated": 0.0,
	&"world_change": -2.0,
	&"hint": -3.0,  ## harp: meeting someone who needs help
	&"home_call": 0.0,  ## glockenspiel: everyone is helped
	&"home": 0.0,  ## flute: home for Christmas
	&"snort": 2.0,
}

var _streams: Dictionary = {}  ## id -> AudioStream, or null if there is no file


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.item_picked.connect(func(_i: ItemData, _t: int) -> void: play(&"pickup"))
	Events.patient_treated.connect(func(_p: PatientData, _t: int) -> void: play(&"treated"))
	Events.world_changed.connect(func(_id: StringName, _t: int) -> void: play(&"world_change"))
	Events.hint_shown.connect(func(_p: PatientData) -> void: play(&"hint"))
	Events.home_call_started.connect(func(_t: int) -> void: play(&"home_call"))
	Events.run_finished.connect(func(_t: int) -> void: play(&"home"))


func play(id: StringName, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var sound := stream(id)
	if sound == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = sound
	player.volume_db = VOLUME.get(id, 0.0) + volume_db
	player.pitch_scale = pitch
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


## The sound's stream, or null if there is no file for it.
func stream(id: StringName) -> AudioStream:
	if not _streams.has(id):
		_streams[id] = _find(id)
	return _streams[id]


func _find(id: StringName) -> AudioStream:
	for ext in EXTENSIONS:
		var path := "%s%s.%s" % [FOLDER, id, ext]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null
