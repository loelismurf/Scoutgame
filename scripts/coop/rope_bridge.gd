# Koop-Mission «Seilbrücke am Tannbach» (Konzept 5: Seilbrücke bauen; Balancing 6: Koop-Mission mit
# Solo-Variante). Zwei Personen braucht es:
#   Ostufer: jemand hält das Seil gespannt («Seil halten»).
#   Westufer: jemand bringt das Material und knüpft den Mastwurf («Mastwurf knüpfen»).
# Allein: Luca oder Ayla mitnehmen – sie gehen ans andere Ufer und halten das Seil (etwas langsamer).
# Die Übungsbrücke steht danach eine Weile und wird dann wieder abgebaut («Leave no trace»).
#
# Der Server entscheidet alles (request_hold / request_tie); die Brücke zeigt nur an.
# Werte: data/balancing/groups.tres (Material, Knoten, Haltezeit, Standzeit).
class_name RopeBridge
extends Node3D

## Quest-Ziel «interact» mit dieser ID zählt beim Fertigbauen (für Knüpfende und Haltende).
const INTERACTION_ID: String = "seilbruecke"
## So nah (m) muss man (oder der Begleiter) am Pfosten stehen.
const ANCHOR_REACH: float = 4.0
## Länge eines Brückenstücks (SECTION in tools/blender/buildings/make_suspension_bridge.py).
const PLANK_GAP: float = 0.42
## Abstand vom Pfosten zum ersten Brett und Länge des Seilstücks (END_LENGTH im Blender-Skript).
const POST_GAP: float = 0.6
const ROPES_LENGTH: float = 0.6
const SECTION_MODEL: PackedScene = preload("res://assets/models/buildings/suspension_bridge_section.glb")
const ROPES_MODEL: PackedScene = preload("res://assets/models/buildings/suspension_bridge_ropes.glb")

## Abstand der beiden Pfosten (m), quer über den Bach.
@export var span: float = 11.0

@onready var _west: Interactable = $WestAnchor/Interactable
@onready var _east: Interactable = $EastAnchor/Interactable
@onready var _deck: StaticBody3D = $Deck
@onready var _status: Label3D = $Status

# Server: Wer hält gerade? {player: Spieler-ID, until: Ticks in ms}
var _holder: Dictionary = {}
# Spielzeit (Sekunden seit Start), bis zu der die Brücke steht; 0 = nicht gebaut.
var _built_until: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	_west.interacted.connect(func(user: Node3D) -> void: _use(user, "tie"))
	_east.interacted.connect(func(user: Node3D) -> void: _use(user, "hold"))
	_set_built(false)
	_layout.call_deferred()
	if Network.is_online() and Network.is_server():
		var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
		if sync != null:
			sync.player_entered.connect(func(peer_id: int) -> void:
				_sync_state.rpc_id(peer_id, _seconds_left(), _holder_name()))


func config() -> GroupConfig:
	return GameData.groups


func is_built() -> bool:
	return _deck.visible


func west_position() -> Vector3:
	return $WestAnchor.global_position


func east_position() -> Vector3:
	return $EastAnchor.global_position


func _use(user: Node3D, action: String) -> void:
	if user is Player:
		Client.coop(self, action)


# --- Server -----------------------------------------------------------------------------------

## Am Ostufer: das Seil halten (gilt hold_seconds lang).
func request_hold(player_id: int) -> RequestResult:
	if not Server._is_near(player_id, east_position(), ANCHOR_REACH):
		return Server._fail(player_id, TranslationServer.translate("Geh näher an den Pfosten."))
	if is_built():
		return Server._fail(player_id, TranslationServer.translate("Die Brücke steht schon."))
	_holder = {"player": player_id, "until": Time.get_ticks_msec() + int(config().hold_seconds * 1000.0)}
	Server._notify(player_id, TranslationServer.translate("Du hältst das Seil. Jetzt muss jemand am Westufer den Mastwurf knüpfen."))
	for member: int in Server.groups.members_of(player_id):
		if member != player_id:
			Server._notify(member, TranslationServer.translate("%s hält das Seil am Ostufer – knüpfe den Mastwurf am Westufer!") % Server.display_name_of(player_id))
	_broadcast()
	return RequestResult.success()


## Am Westufer: Material bringen und den Knoten knüpfen. Braucht jemanden, der am Ostufer hält.
func request_tie(player_id: int) -> RequestResult:
	var state: PlayerState = Server.get_state(player_id)
	if state == null or not Server._is_near(player_id, west_position(), ANCHOR_REACH):
		return Server._fail(player_id, TranslationServer.translate("Geh näher an den Pfosten."))
	if is_built():
		return Server._fail(player_id, TranslationServer.translate("Die Brücke steht schon."))
	var knot: KnotData = GameData.get_knot(config().bridge_knot)
	if knot != null and state.progression.get_stat("knot:" + knot.id) <= 0:
		return Server._fail(player_id, TranslationServer.translate("Dafür brauchst du den %s (Knotenkunde bei der Eule).") % knot.display_name)
	for item_id: String in config().bridge_costs:
		if not state.inventory.has(item_id, int(config().bridge_costs[item_id])):
			return Server._fail(player_id, TranslationServer.translate("Es fehlt Material: %s") % describe_costs())
	var helper: int = _human_holder(player_id)
	var companions: CompanionManager = Server.companion_manager()
	var companion_holds: bool = companions != null \
		and companions.is_companion_at(player_id, east_position(), ANCHOR_REACH)
	if helper < 0 and not companion_holds:
		if companions != null and companions.companion_of(player_id) != null:
			var figure: Npc = companions.companion_of(player_id)
			var seconds: float = companions.send_to(player_id, east_position())
			Server._notify(player_id, "%s: %s" % [figure.data.display_name,
				TranslationServer.translate("Ich geh rüber und halte das Seil! (ca. %d s)") % ceili(seconds)])
			return RequestResult.success()
		return Server._fail(player_id, TranslationServer.translate("Jemand muss am Ostufer das Seil halten – frag deine Gruppe oder nimm Luca oder Ayla mit."))
	for item_id: String in config().bridge_costs:
		state.inventory.remove(item_id, int(config().bridge_costs[item_id]))
	_built_until = _clock + config().bridge_minutes * 60.0
	_holder = {}
	_set_built(true)
	_broadcast()
	_credit(player_id)
	if helper >= 0:
		_credit(helper)
	elif companions != null:
		companions.follow(player_id)
	Server.share_with_group(player_id, QuestEvent.new(QuestEvent.OBJECT_INTERACTED, INTERACTION_ID))
	return RequestResult.success()


## Material als Text, z. B. «4× Seil, 6× Holz».
func describe_costs() -> String:
	var parts: PackedStringArray = []
	for item_id: String in config().bridge_costs:
		var item: ItemData = GameData.get_item(item_id)
		parts.append("%d× %s" % [int(config().bridge_costs[item_id]), item.display_name if item != null else item_id])
	return ", ".join(parts)


func _credit(player_id: int) -> void:
	Server._notify(player_id, TranslationServer.translate("Die Seilbrücke steht! Der Mastwurf hält."))
	Server.count_stat(player_id, "coop_missions")
	Server._process_quest_event(player_id, QuestEvent.new(QuestEvent.OBJECT_INTERACTED, INTERACTION_ID))


# Ein anderer Spieler, der gerade am Ostufer hält (oder −1).
func _human_holder(player_id: int) -> int:
	if _holder.is_empty() or Time.get_ticks_msec() > int(_holder["until"]):
		return -1
	var holder: int = _holder["player"]
	if holder == player_id or Server.get_state(holder) == null:
		return -1
	return holder if Server._is_near(holder, east_position(), ANCHOR_REACH) else -1


func _process(delta: float) -> void:
	_clock += delta
	if not Network.is_server():
		if _built_until > 0.0:
			_update_status()
		return
	if _built_until > 0.0 and _clock >= _built_until:
		_built_until = 0.0
		_set_built(false)
		_broadcast()
	elif not _holder.is_empty() and Time.get_ticks_msec() > int(_holder["until"]):
		_holder = {}
		_broadcast()
	_update_status()


func _seconds_left() -> float:
	return maxf(_built_until - _clock, 0.0) if _built_until > 0.0 else 0.0


func _holder_name() -> String:
	return Server.display_name_of(_holder["player"]) if not _holder.is_empty() else ""


func _broadcast() -> void:
	if Network.is_online() and Network.is_server():
		_sync_state.rpc(_seconds_left(), _holder_name())


@rpc("authority", "call_remote", "reliable")
func _sync_state(seconds_left: float, holder_name: String) -> void:
	_built_until = _clock + seconds_left if seconds_left > 0.0 else 0.0
	_set_built(seconds_left > 0.0)
	_status.set_meta(&"holder", holder_name)
	_update_status()


# --- Anzeige ----------------------------------------------------------------------------------

func _set_built(built: bool) -> void:
	_deck.visible = built
	_deck.process_mode = Node.PROCESS_MODE_INHERIT if built else Node.PROCESS_MODE_DISABLED
	_west.prompt_text = tr("Seilbrücke: Mastwurf knüpfen")
	_east.prompt_text = tr("Seilbrücke: Seil halten")
	_west.enabled = not built
	_east.enabled = not built


func _update_status() -> void:
	if is_built():
		_status.text = tr("Seilbrücke – steht noch %d min") % ceili(_seconds_left() / 60.0)
		return
	var holder_name: String = _holder_name() if Network.is_server() else String(_status.get_meta(&"holder", ""))
	if holder_name.is_empty():
		_status.text = tr("Seilbrücke (Koop)\nOstufer: Seil halten · Westufer: Mastwurf knüpfen")
	else:
		_status.text = tr("%s hält das Seil – jetzt knüpfen!") % holder_name


## Pfosten auf den Boden setzen und die Brücke dazwischen auslegen (nach dem Aufsetzen der Welt).
func _layout() -> void:
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	var west: Node3D = $WestAnchor
	var east: Node3D = $EastAnchor
	west.position = Vector3(-span * 0.5, 0.0, 0.0)
	east.position = Vector3(span * 0.5, 0.0, 0.0)
	if world != null:
		for anchor: Node3D in [west, east]:
			anchor.global_position = world.ground_position(anchor.global_position)
	_status.position = Vector3(0.0, maxf(west.position.y, east.position.y) + 2.6, 0.0)
	_build_deck(west.position + Vector3(POST_GAP, 0.35, 0.0), east.position + Vector3(-POST_GAP, 0.35, 0.0))


# Brückenstücke in einem leichten Bogen nach unten, Seile bis zu den Pfosten, eine Kollisionsrampe.
func _build_deck(start: Vector3, end: Vector3) -> void:
	for child: Node in _deck.get_children():
		child.queue_free()
	var length: float = start.distance_to(end)
	var count: int = maxi(int(length / PLANK_GAP), 2)
	var sag: float = 0.35
	var points: Array[Vector3] = []
	for i: int in count + 1:
		var t: float = float(i) / count
		points.append(start.lerp(end, t) + Vector3(0.0, -sag * 4.0 * t * (1.0 - t), 0.0))
	var section_mesh: Mesh = _mesh_of(SECTION_MODEL)
	for i: int in count + 1:
		var along: Vector3 = points[mini(i + 1, count)] - points[maxi(i - 1, 0)]
		_add_piece(section_mesh, points[i], along, length / count / PLANK_GAP)
	# Übergang: Handläufe vom ersten und letzten Brett zu den Pfosten.
	var ropes_mesh: Mesh = _mesh_of(ROPES_MODEL)
	var gap: float = POST_GAP - PLANK_GAP * 0.5
	for tip: Array in [[points[0], -1.0], [points[count], 1.0]]:
		_add_piece(ropes_mesh, tip[0] + Vector3(tip[1] * (POST_GAP - gap * 0.5), 0.0, 0.0), Vector3.RIGHT, gap / ROPES_LENGTH)
	# Begehbar: flache Kollisionsstücke entlang der Bretter.
	for i: int in count:
		var piece := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(points[i].distance_to(points[i + 1]) + 0.05, 0.1, 1.2)
		piece.shape = box
		_deck.add_child(piece)
		piece.position = (points[i] + points[i + 1]) * 0.5
		piece.rotation.z = atan2(points[i + 1].y - points[i].y, points[i + 1].x - points[i].x)


# Ein Stück der Brücke, das in Richtung «along» zeigt; «stretch» gleicht kleine Unterschiede in der Länge aus.
func _add_piece(mesh: Mesh, at: Vector3, along: Vector3, stretch: float) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = at
	piece.rotation.z = atan2(along.y, along.x)
	piece.scale.x = stretch
	_deck.add_child(piece)


func _mesh_of(model: PackedScene) -> Mesh:
	var scene: Node = model.instantiate()
	var mesh: Mesh = (scene.get_node("Model") as MeshInstance3D).mesh
	scene.free()
	return mesh
