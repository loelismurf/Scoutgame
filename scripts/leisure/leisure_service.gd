# Freizeit auf dem Server: Angeln, Bogenschiessen und Lieder am Feuer.
#   Angeln:  cast (auswerfen) → der Server wählt Fisch und Zeitpunkt → «bite» → hook (anschlagen) → land (gelandet)
#   Bogen:   die Treffer einer ganzen Runde; der Server zählt die Punkte selbst
#   Musik:   wie viele Töne getroffen wurden
# Der Server prüft Ausrüstung, Ort und Zeiten; das Geschick (Spannung, Zielen, Takt) spielt sich im Programm der Person ab.
# Erreichbar über Server.leisure; Anfragen vom Client über Client.fish, Client.archery, Client.song.
class_name LeisureService
extends RefCounted

## Etwas ist beim Angeln passiert: «bite» {window, strength}, «escaped» {}, «caught» {id, length, kept, is_new, is_record}.
signal fishing_event(player_id: int, event: StringName, data: Dictionary)

const BITE: StringName = &"bite"
const ESCAPED: StringName = &"escaped"
const CAUGHT: StringName = &"caught"
## Fähigkeiten, die dabei wachsen (data/skills/).
const FISHING_SKILLS: Array[String] = ["natur"]
const ARCHERY_SKILLS: Array[String] = ["ueberleben"]
const MUSIC_SKILLS: Array[String] = ["kreativitaet"]
enum Phase { WAITING, BITTEN, HOOKED }
## So viel länger wartet der Server auf das Anschlagen (langsame Verbindung).
const NETWORK_SLACK: float = 0.8
## Abweichung beim Auswerfen, die der Server noch gelten lässt (Meter).
const CAST_SLACK: float = 2.0
## Kleine Fische sind häufiger: Die Länge ist eine Zufallszahl hoch diesem Wert.
const SMALL_FISH_POWER: float = 1.8

# Spieler → {number, phase, fish, length, since}
var _casts: Dictionary[int, Dictionary] = {}
var _cast_count: int = 0
var _server: Node


func _init(server: Node) -> void:
	_server = server


func config() -> LeisureConfig:
	return GameData.leisure


## Spieler ist gegangen.
func forget(player_id: int) -> void:
	_casts.erase(player_id)


# ---------------------------------------------------------------------------------------------- Angeln

func request_fish(player_id: int, action: String, spot: Vector3) -> RequestResult:
	match action:
		"cast":
			return _cast(player_id, spot)
		"cast_relaxed":  # Bedienungshilfe: Der Biss wartet länger, sonst ist alles gleich
			return _cast(player_id, spot, Accessibility.CONFIG.bite_time)
		"hook":
			return _hook(player_id)
		"land":
			return _land(player_id)
		"stop":
			_casts.erase(player_id)
			return RequestResult.success()
	return RequestResult.failure("Ungültige Anfrage.")


func _cast(player_id: int, spot: Vector3, bite_factor: float = 1.0) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	var player: Node3D = _server.get_player_node(player_id)
	if state == null or player == null:
		return RequestResult.failure("Spieler unbekannt.")
	if state.inventory.count(config().rod.id) == 0:
		return _server._fail(player_id, "Dir fehlt eine Angelrute (Werkbank oder Dorfladen).")
	var world: GameWorld = GameWorld.of(player)
	var depth: float = depth_at(world, spot)
	if depth < config().min_water_depth or player.global_position.distance_to(spot) > config().cast_distance + CAST_SLACK:
		return _server._fail(player_id, "Hier ist das Wasser zu weit weg oder zu flach.")
	var clock := player.get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	var fish: FishData = choose_fish(depth, clock.hour(), clock.weather().id, randf())
	if fish == null:
		return _server._fail(player_id, "Hier beisst heute nichts.")
	_cast_count += 1
	_casts[player_id] = {
		"number": _cast_count, "phase": Phase.WAITING, "fish": fish, "since": _now(), "window": config().bite_seconds * bite_factor,
		"length": roundi(lerpf(fish.length.x, fish.length.y, pow(randf(), SMALL_FISH_POWER))),
	}
	var wait: float = randf_range(config().bite_wait.x, config().bite_wait.y)
	_server.get_tree().create_timer(wait).timeout.connect(_on_bite_time.bind(player_id, _cast_count))
	return RequestResult.success()


## Wassertiefe über dem Seegrund an dieser Stelle (0 = kein See).
static func depth_at(world: GameWorld, spot: Vector3) -> float:
	if world == null or StoryInstances.is_instance_position(spot):
		return 0.0
	var level: float = world.streamer.sampler.lake_level_at(spot.x, spot.z)
	return maxf(level - world.streamer.height_at(spot.x, spot.z), 0.0) if level > -INF else 0.0


## Welche Art beisst? ticket: Zufallszahl 0–1.
static func choose_fish(depth: float, hour: float, weather_id: String, ticket: float) -> FishData:
	var total: float = 0.0
	for fish: FishData in GameData.get_all_fish():
		total += fish.chance(depth, hour, weather_id)
	var rest: float = ticket * total
	for fish: FishData in GameData.get_all_fish():
		var chance: float = fish.chance(depth, hour, weather_id)
		rest -= chance
		if chance > 0.0 and rest <= 0.0:
			return fish
	return null


# Ein alter Timer (inzwischen neu ausgeworfen oder aufgehört) wirkt nicht mehr.
func _on_bite_time(player_id: int, number: int) -> void:
	var cast: Dictionary = _casts.get(player_id, {})
	if cast.get("number", -1) != number or cast.phase != Phase.WAITING:
		return
	cast.phase = Phase.BITTEN
	cast.since = _now()
	fishing_event.emit(player_id, BITE, {"window": cast.window, "strength": (cast.fish as FishData).strength})
	_server.get_tree().create_timer(float(cast.window) + NETWORK_SLACK).timeout.connect(_on_bite_over.bind(player_id, number))


func _on_bite_over(player_id: int, number: int) -> void:
	var cast: Dictionary = _casts.get(player_id, {})
	if cast.get("number", -1) == number and cast.phase == Phase.BITTEN:
		_casts.erase(player_id)
		fishing_event.emit(player_id, ESCAPED, {})


func _hook(player_id: int) -> RequestResult:
	var cast: Dictionary = _casts.get(player_id, {})
	if cast.is_empty() or cast.phase != Phase.BITTEN:
		_casts.erase(player_id)
		return RequestResult.failure("Zu früh oder zu spät.")
	cast.phase = Phase.HOOKED
	cast.since = _now()
	return RequestResult.success()


func _land(player_id: int) -> RequestResult:
	var cast: Dictionary = _casts.get(player_id, {})
	if cast.is_empty() or cast.phase != Phase.HOOKED or _now() - float(cast.since) < config().land_seconds * 0.8:
		return RequestResult.failure("So schnell geht das nicht.")
	_casts.erase(player_id)
	var fish: FishData = cast.fish
	var length: int = cast.length
	var state: PlayerState = _server.get_state(player_id)
	var is_new: bool = state.progression.get_stat("fish:" + fish.id) == 0
	var is_record: bool = length > state.progression.get_stat("fish_length:" + fish.id)
	var is_kept: bool = length >= fish.keep_from
	if is_kept:
		state.inventory.add_or_overflow(fish.item.id, 1)
		_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	_server.count_stat(player_id, "fish:" + fish.id)
	_server.count_stat(player_id, "fish_caught")
	if is_new:
		_server.count_stat(player_id, "fish_species")
	_server.raise_stat(player_id, "fish_length:" + fish.id, length)
	_server.grant_xp(player_id, state.progression.repeat_xp("fish:" + fish.id, fish.reward_xp, ServerTime.week_index(), is_new), FISHING_SKILLS)
	fishing_event.emit(player_id, CAUGHT, {"id": fish.id, "length": length, "kept": is_kept, "is_new": is_new, "is_record": is_record and not is_new})
	_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.MINIGAME_DONE, "fish:" + fish.id))
	return RequestResult.success()


# ---------------------------------------------------------------------------------------------- Bogenschiessen

## hits: Treffer der Runde als Abstand von der Scheibenmitte in Metern (rechts, oben).
func request_archery(player_id: int, hits: PackedVector2Array) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or hits.size() != config().arrows:
		return RequestResult.failure("Ungültige Runde.")
	if not _server._is_near_group(player_id, ArcheryRange.GROUP):
		return _server._fail(player_id, "Bogenschiessen kannst du nur bei den Zielscheiben.")
	var points: int = config().points_of_round(hits)
	var first_time: bool = state.progression.get_stat("archery_rounds") == 0
	_server.count_stat(player_id, "archery_rounds")
	if points > state.progression.get_stat("archery_best"):
		_server.raise_stat(player_id, "archery_best", points)
		if not first_time:
			_server._notify(player_id, TranslationServer.translate("Neuer Rekord: %d Punkte!") % points)
	_server.grant_xp(player_id, state.progression.repeat_xp("archery", config().archery_xp, ServerTime.week_index(), first_time), ARCHERY_SKILLS)
	_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.MINIGAME_DONE, "archery:round"))
	if points >= config().good_round:
		_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.MINIGAME_DONE, "archery:good"))
	return RequestResult.success()


# ---------------------------------------------------------------------------------------------- Musik

## hit_count: so viele Töne wurden getroffen. with_chords = fortgeschrittener Modus mit Griffen, dafür braucht es das Rondo.
## owns_printed_book: Antwort aus dem Profil. Manche Lieder dürfen nur Leute spielen, denen das gedruckte Rondo gehört (E-161).
func request_song(player_id: int, song_id: String, hit_count: int, with_chords: bool = false, owns_printed_book: bool = false) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	var song: SongData = GameData.get_song(song_id)
	var total: int = 0 if song == null else (song.strokes.size() if with_chords else song.notes.size())
	if state == null or total == 0 or not song.is_playable(with_chords) or hit_count < 0 or hit_count > total:
		return RequestResult.failure("Dieses Lied gibt es nicht.")
	if not may_play_music(state, _server._is_near_group(player_id, SongSpot.GROUP), _server._is_near_station(player_id, "feuerstelle")):
		return _server._fail(player_id, "Musik machst du an einem Feuer, mit deiner Gitarre.")
	if (with_chords or song.in_songbook) and not has_songbook(state):
		return _server._fail(player_id, "Dafür brauchst du dein Rondo.")
	if song.needs_printed_book and not owns_printed_book:
		return _server._fail(player_id, "Dieses Lied gibt es nur für Leute, die das Rondo als gedrucktes Buch besitzen.")
	var share: int = roundi(100.0 * hit_count / total)
	if share < config().song_done_from * 100.0:
		return _server._fail(player_id, "Das war noch etwas holprig – versuch es nochmals.")
	var key: String = stat_key(song_id, with_chords)
	var first_time: bool = state.progression.get_stat(key) == 0
	_server.raise_stat(player_id, key, share)
	_server.count_stat(player_id, "songs_played")
	_count_learned(player_id, state)
	var xp: int = roundi(song.reward_xp * (config().advanced_xp_factor if with_chords else 1.0))
	_server.grant_xp(player_id, state.progression.repeat_xp(key, xp, ServerTime.week_index(), first_time), MUSIC_SKILLS)
	_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.MINIGAME_DONE, "song:" + song_id))
	if with_chords:
		_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.MINIGAME_DONE, "chords:" + song_id))
	return RequestResult.success()


## Unter diesem Zähler steht das beste Ergebnis in Prozent.
static func stat_key(song_id: String, with_chords: bool) -> String:
	return ("chords:" if with_chords else "song:") + song_id


static func has_songbook(state: PlayerState) -> bool:
	return state.inventory.count(GameData.leisure.songbook.id) > 0


## Kann man das Lied (ab song_learned_from), egal in welchem Modus?
static func is_learned(progression: Progression, song_id: String) -> bool:
	var best: int = maxi(progression.get_stat(stat_key(song_id, false)), progression.get_stat(stat_key(song_id, true)))
	return best >= roundi(GameData.leisure.song_learned_from * 100.0)


# Gezählt wird immer neu statt eins dazu: So zählt jedes Lied genau einmal, auch mit älteren Spielständen.
func _count_learned(player_id: int, state: PlayerState) -> void:
	var songbook: ItemData = config().songbook
	var had_unlocked: bool = state.progression.is_unlocked(songbook)
	var learned: int = 0
	for song: SongData in GameData.get_all_songs():
		if is_learned(state.progression, song.id):
			learned += 1
	_server.raise_stat(player_id, "songs_learned", learned)
	if not had_unlocked and state.progression.is_unlocked(songbook):
		_server._notify(player_id, tr("Du kannst alle Grundlieder! Jetzt bist du bereit für das Rondo. Frag Ayla danach."))


## Am Platz mit der Leihgitarre immer, an jedem anderen Feuer mit der eigenen.
static func may_play_music(state: PlayerState, at_song_spot: bool, at_fire: bool) -> bool:
	return at_song_spot or at_fire and state.inventory.count(GameData.leisure.guitar.id) > 0


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
