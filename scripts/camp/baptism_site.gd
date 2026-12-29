# Der Taufplatz nahe beim Lager: Fackelweg, Ratsfeuer und die Runde. Szenen: scenes/camp/taufplatz*.tscn, geschrieben von
# tools/world/make_story_places.py. Mitte = Ratsfeuer, +Z zeigt zum Lager.
#
# Der Server stellt ihn für die Person auf, die getauft wird (CampBaptism). Die anderen sehen nichts davon. Was wann zu sehen
# ist, bestimmen die StoryPresence darin nach dem Stand der Aufgabe camp_taufe.
class_name BaptismSite
extends Node3D

const GROUP: StringName = &"baptism_sites"


func _ready() -> void:
	add_to_group(GROUP)
	_put_on_ground()
	Client.needs_changed.connect(_update)
	_update()


## Wird man hier selbst getauft?
func is_mine() -> bool:
	var state: PlayerState = Client.get_state()
	return state != null and String(get_meta(&"owner", "")) == Permissions.camp_owner(state.account_id)


func _update() -> void:
	var mine: bool = is_mine()
	if visible != mine:
		visible = mine
		process_mode = Node.PROCESS_MODE_INHERIT if mine else Node.PROCESS_MODE_DISABLED


# Jedes Ding setzt sich selbst auf den Boden, wie am Lagerplatz (find_children nennt zuerst die Gruppe, dann ihren Inhalt).
func _put_on_ground() -> void:
	var world: GameWorld = GameWorld.of(self)
	if world == null:
		return
	for node: Node in find_children("*", "Node3D", true, false):
		if node.is_in_group(GameWorld.SNAP_GROUP):
			var thing := node as Node3D
			thing.global_position = world.ground_position(thing.global_position, float(thing.get_meta(&"ground_offset", 0.0)))
