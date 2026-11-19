class_name SleighAudio
extends Node
## The horse and sleigh sounds: hooves, sleigh bells and runners on the snow
## that loop while moving (quicker and louder with speed; the runners hiss
## harder in a drift, and hooves and runners go quiet in the air), a crack
## of the reins for every boost with a neigh now and then, a snort when she
## tires or bumps into something, and a neigh to set off.
## Pauses with the game, like the sleigh it belongs to.

const HOOVES_DB := 2.0  ## the gallop recording is quiet next to the others
const BELLS_DB := -8.0  ## Mike: -6 always on was too much, -15 inaudible; now louder but in bursts
const RUNNERS_DB := -9.0
const REINS_GAP := 0.6
const NEIGH_GAP := 4.0  ## seconds between neighs, so boosting does not spam them
const SNORT_GAP := 3.0

var sleigh: Sleigh

var _hooves: AudioStreamPlayer
var _bells: AudioStreamPlayer
var _runners: AudioStreamPlayer
var _slide := 0.0  ## runner loudness, 0..1
var _next_reins := 0.0
var _level := 0.0  ## hoof loudness, 0..1, eased towards where it should be
var _was_boosting := false
var _was_tired := false
var _next_neigh := 0.0
var _next_snort := 0.0
var _clock := 0.0
var _bells_on := true  ## the bells come and go in bursts rather than ringing all the time
var _bells_switch := 2.5  ## seconds until the bells next start or stop


func _ready() -> void:
	_hooves = _loop(&"hooves")
	_bells = _loop(&"bells")
	_runners = _loop(&"runners")
	if sleigh != null:
		sleigh.bumped.connect(_on_bumped)
	# Off we go: a neigh once the first card is closed and the night starts.
	get_tree().create_timer(0.6, false).timeout.connect(_neigh.bind(&"neigh_short"))


func _process(dt: float) -> void:
	if sleigh == null:
		return
	_clock += dt
	var speed := absf(sleigh.speed())
	var pace := clampf(speed / sleigh.cruise_speed, 0.0, 1.4)
	var want := 0.0 if speed < 0.6 else lerpf(0.35, 1.0, minf(pace, 1.0))
	if sleigh.air_time > 0.15:
		want *= 0.15  # hooves off the ground
	_level = lerpf(_level, want, 1.0 - exp(-8.0 * dt))
	if _hooves != null:
		_hooves.volume_db = linear_to_db(maxf(_level, 0.0001)) + HOOVES_DB
		_hooves.pitch_scale = lerpf(0.8, 1.2, pace / 1.4)
	if _bells != null:
		# The bells shake with the horse's stride, so they keep ringing in a jump.
		# They come and go: a jingle of a couple of seconds, then a rest of a
		# few, and always ring while boosting. Quiet at a walk.
		_bells_switch -= dt
		if _bells_switch <= 0.0:
			_bells_on = not _bells_on
			_bells_switch = randf_range(1.5, 3.0) if _bells_on else randf_range(3.0, 6.0)
		var ring := clampf((pace - 0.25) / 0.75, 0.0, 1.0)
		if not (_bells_on or sleigh.boosting):
			ring = 0.0
		_bells.volume_db = linear_to_db(maxf(lerpf(db_to_linear(_bells.volume_db - BELLS_DB), ring, 1.0 - exp(-6.0 * dt)), 0.0001)) + BELLS_DB
		_bells.pitch_scale = lerpf(0.92, 1.08, pace / 1.4)
	if _runners != null:
		var hiss := 0.0 if speed < 0.6 else lerpf(0.2, 1.0, minf(pace, 1.0))
		if sleigh.drifting:
			hiss = minf(hiss * 1.8, 1.6)
		if sleigh.air_time > 0.1:
			hiss = 0.0
		_slide = lerpf(_slide, hiss, 1.0 - exp(-10.0 * dt))
		_runners.volume_db = linear_to_db(maxf(_slide, 0.0001)) + RUNNERS_DB
		_runners.pitch_scale = lerpf(0.85, 1.15, pace / 1.4)

	if sleigh.boosting and not _was_boosting:
		if _clock >= _next_reins:
			_next_reins = _clock + REINS_GAP
			Sfx.play(&"reins", 0.0, randf_range(0.95, 1.1))
		if randf() < 0.5:
			_neigh(&"neigh" if randf() < 0.6 else &"neigh_short")
	_was_boosting = sleigh.boosting
	if sleigh.tired and not _was_tired:
		_snort(0.0)
	_was_tired = sleigh.tired


## A sound that loops, started silent; _process sets how loud it is.
func _loop(id: StringName) -> AudioStreamPlayer:
	var sound := Sfx.stream(id)
	if sound == null:
		return null
	sound = sound.duplicate()
	if sound is AudioStreamOggVorbis:
		(sound as AudioStreamOggVorbis).loop = true
	var player := AudioStreamPlayer.new()
	player.stream = sound
	player.volume_db = -80.0
	add_child(player)
	player.play()
	return player


func _neigh(id: StringName) -> void:
	if _clock < _next_neigh:
		return
	_next_neigh = _clock + NEIGH_GAP
	Sfx.play(id, -5.0, randf_range(0.95, 1.08))


func _snort(volume_db: float) -> void:
	if _clock < _next_snort:
		return
	_next_snort = _clock + SNORT_GAP
	Sfx.play(&"snort", volume_db, randf_range(0.9, 1.1))


func _on_bumped(strength: float) -> void:
	if strength > 6.0:
		_snort(-4.0)
