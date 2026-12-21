extends Node
## Plays sound effects by id from sfx.json. Autoload, so any scene can call Sfx.play(&"id").
## Every sound is loaded at startup. The voices are nodes in this scene: add more there if needed.

const DATA_PATH: String = "res://assets/data/audio/sfx.json"

var _rows: Dictionary[StringName, Dictionary] = {}
var _streams: Dictionary[StringName, AudioStream] = {}
var _voices: Array[AudioStreamPlayer] = []
var _started: PackedInt64Array = PackedInt64Array()


func _ready() -> void:
	for child: Node in %Voices.get_children():
		_voices.append(child as AudioStreamPlayer)
		_started.append(0)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not parsed is Array:
		push_error("Sfx: %s is not a list" % DATA_PATH)
		return
	for row: Dictionary in parsed:
		var id: StringName = StringName(str(row["id"]))
		_rows[id] = row
		if str(row["path"]) != "":
			_streams[id] = load(str(row["path"])) as AudioStream


func has_id(id: StringName) -> bool:
	return _rows.has(id)


## pitch multiplies the sound's own pitch: raise it step by step for streaks.
func play(id: StringName, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not _rows.has(id):
		push_warning("Sfx: no row for '%s' in sfx.json" % id)
		return
	var stream: AudioStream = _streams.get(id)
	if stream == null:
		return
	var row: Dictionary = _rows[id]
	var spread: float = float(row["pitch_random"])
	var index: int = _pick_voice()
	var voice: AudioStreamPlayer = _voices[index]
	voice.stream = stream
	voice.volume_db = float(row["volume_db"]) + volume_db
	voice.pitch_scale = maxf(pitch * (1.0 + randf_range(-spread, spread)), 0.01)
	voice.play()
	_started[index] = Time.get_ticks_usec()


## Silences everything at once.
func stop_all() -> void:
	for voice: AudioStreamPlayer in _voices:
		voice.stop()


## A free voice, or the one that has been playing longest.
func _pick_voice() -> int:
	var oldest: int = 0
	for i: int in _voices.size():
		if not _voices[i].playing:
			return i
		if _started[i] < _started[oldest]:
			oldest = i
	return oldest
