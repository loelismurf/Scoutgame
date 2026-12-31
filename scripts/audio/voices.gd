# Spricht Dialoge und Erzähltexte (Autoload «Voices»). Jede Figur hat ihre eigene Stimme, und man hört sie von dort, wo sie steht.
#
#   Voices.say(npc_id, name, text)   eine Figur spricht (Dialogfenster)
#   Voices.narrate(text)             die Erzählstimme liest vor (Zwischenszenen)
#   Voices.tell(title, text)         eine Meldung: Figur oder Erzählstimme, je nach Titel
#
# Welche Datei zu welchem Absatz gehört, steht in data/voices/index.json. Verzeichnis und Dateien schreibt
# tools/voices/make_voices.py. Fehlt ein Absatz, bleibt es dort still. Reine Darstellung: Der Server weiss nichts davon.
extends Node

## Ein Absatz hat begonnen (für Tests).
signal started(clip: String)

const INDEX_PATH: String = "res://data/voices/index.json"
const FOLDER: String = "res://assets/audio/voices/de/"
const NARRATOR: String = "erzaehler"
const BUS: StringName = &"Voices"
const CONFIG: VoiceConfig = preload("res://data/balancing/voices.tres")

# Stimme → {"name", "lines": Absatz → Datei, "patterns": Muster mit «*» → Datei}
var _index: Dictionary = {}
var _voices_by_name: Dictionary[String, String] = {}
# Was noch gesprochen wird: Dateien «stimme/datei.ogg» der Reihe nach.
var _queue: Array[String] = []
var _last: Array[String] = []
var _speaker: Node3D = null
var _is_dialog: bool = false
var _pause: float = 0.0
var _near := AudioStreamPlayer3D.new()  # Figuren
var _flat := AudioStreamPlayer.new()  # Erzählstimme


func _ready() -> void:
	set_process(false)
	if LaunchMode.is_pure_server or not FileAccess.file_exists(INDEX_PATH):
		return
	_index = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
	for voice: String in _index:
		_voices_by_name[_index[voice]["name"]] = voice
	_near.unit_size = CONFIG.full_volume_distance
	_near.max_distance = CONFIG.reach
	for player: Node in [_near, _flat]:
		player.set("bus", BUS)
		add_child(player)
	Client.notified.connect(_on_notified)


func _process(delta: float) -> void:
	if is_instance_valid(_speaker) and _speaker.is_inside_tree():
		_near.global_position = _speaker.global_position + Vector3.UP * CONFIG.mouth_height
	if _near.playing or _flat.playing:
		_pause = CONFIG.pause_seconds
		return
	_pause -= delta
	if _pause > 0.0:
		return
	if _queue.is_empty():
		set_process(false)
	else:
		_start(_queue.pop_front())


# ---------------------------------------------------------------------------------------------- Sprechen

## Eine Figur spricht im Dialogfenster. Was nicht zu ihrer Stimme gehört (endlose Geschichte), liest die Erzählstimme.
func say(npc_id: String, npc_name: String, text: String) -> void:
	stop()
	_is_dialog = true
	_speaker = _find_figure(npc_id)
	_last = clips_for(voice_of(npc_id, npc_name), text)
	_play(_last)


## Die Erzählstimme liest vor. Antwort: So viele Sekunden dauert es (0 = es bleibt still).
func narrate(text: String) -> float:
	stop()
	return _play(clips_for(NARRATOR, text))


## Eine Meldung im HUD. Läuft gerade ein Gespräch, kommt sie danach.
func tell(title: String, text: String) -> void:
	var clips: Array[String] = clips_for(voice_of("", title), text)
	if clips.is_empty():
		return
	if not (_is_dialog and is_speaking()):
		stop()
		_speaker = _find_figure(voice_of("", title))
	_play(clips)


## Spricht den letzten Text der Figur nochmals.
func repeat() -> void:
	var clips: Array[String] = _last.duplicate()
	var speaker: Node3D = _speaker
	stop()
	_is_dialog = true
	_speaker = speaker
	_play(clips)


func can_repeat() -> bool:
	return not _last.is_empty() and is_audible()


## Das Gespräch ist zu Ende: Die Figur hört auf, eine wartende Meldung der Erzählstimme kommt noch.
func end_dialog() -> void:
	if not _is_dialog:
		return
	_is_dialog = false
	_near.stop()
	_queue.assign(_queue.filter(func(clip: String) -> bool: return clip.begins_with(NARRATOR + "/") and clip not in _last))
	if _flat.playing and _last.any(func(clip: String) -> bool: return _path_of(clip) == _flat.stream.resource_path):
		_flat.stop()
	_last.clear()


func stop() -> void:
	_queue.clear()
	_near.stop()
	_flat.stop()
	_pause = 0.0
	_is_dialog = false
	_speaker = null


func is_speaking() -> bool:
	return _near.playing or _flat.playing or not _queue.is_empty()


func is_audible() -> bool:
	return Sounds.get_volume(BUS) > 0.0 and Sounds.get_volume(&"Master") > 0.0


## Hörprobe für den Regler im Fenster «Ton».
func play_sample() -> void:
	var npc: NpcData = GameData.get_npc(CONFIG.sample_npc)
	stop()
	_play(clips_for(npc.id, npc.greeting))


# ---------------------------------------------------------------------------------------------- Nachschlagen

## Stimme zu einer Figur. Wandernde Figuren der endlosen Geschichte haben wechselnde IDs, bei ihnen zählt der Name.
func voice_of(npc_id: String, npc_name: String) -> String:
	return npc_id if _index.has(npc_id) else _voices_by_name.get(npc_name, NARRATOR)


## Dateien zu einem Text, Absatz für Absatz. Absätze ohne Aufnahme fallen weg.
func clips_for(voice: String, text: String) -> Array[String]:
	var clips: Array[String] = []
	for paragraph: String in tr(text).split("\n\n", false):
		var clip: String = _find(voice, paragraph)
		if clip.is_empty():
			clip = _find(NARRATOR, paragraph)
		if not clip.is_empty() and ResourceLoader.exists(_path_of(clip)):
			clips.append(clip)
	return clips


func _find(voice: String, paragraph: String) -> String:
	var entry: Dictionary = _index.get(voice, {})
	if entry.is_empty():
		return ""
	var file: String = entry["lines"].get(paragraph, "")
	if file.is_empty():
		for pattern: String in entry["patterns"]:
			if paragraph.match(pattern):
				file = entry["patterns"][pattern]
				break
	return "%s/%s" % [voice, file] if not file.is_empty() else ""


# Die nächste Figur mit dieser ID (in Szenen der Geschichte steht manchmal eine zweite).
func _find_figure(npc_id: String) -> Node3D:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var found: Node3D = null
	for node: Node in get_tree().get_nodes_in_group(Npc.GROUP):
		var npc := node as Npc
		if npc == null or npc.data.id != npc_id or not npc.is_visible_in_tree():
			continue
		if found == null or camera == null or camera.global_position.distance_squared_to(npc.global_position) \
				< camera.global_position.distance_squared_to(found.global_position):
			found = npc
	return found


# ---------------------------------------------------------------------------------------------- Abspielen

func _play(clips: Array[String]) -> float:
	if clips.is_empty() or not is_audible():
		return 0.0
	var seconds: float = CONFIG.pause_seconds * (clips.size() - 1)
	for clip: String in clips:
		seconds += (load(_path_of(clip)) as AudioStream).get_length()
	_queue.append_array(clips)
	set_process(true)
	if not _near.playing and not _flat.playing:
		_process(CONFIG.pause_seconds)
	return seconds


func _start(clip: String) -> void:
	var stream := load(_path_of(clip)) as AudioStream
	if is_instance_valid(_speaker) and not clip.begins_with(NARRATOR + "/"):
		_near.stream = stream
		_near.play()
	else:
		_flat.stream = stream
		_flat.play()
	started.emit(clip)


func _path_of(clip: String) -> String:
	return FOLDER + clip


# «Luca: Klar, ich komme mit!» – Begleiter melden sich über die Hinweise am Rand.
func _on_notified(text: String) -> void:
	var parts: PackedStringArray = text.split(": ", true, 1)
	if parts.size() == 2 and _voices_by_name.has(parts[0]):
		tell(parts[0], parts[1])
