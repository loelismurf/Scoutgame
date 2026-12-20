# Der Lagerplatz auf der Lagerwiese: Zelte, Fahne, Kochstelle, Posten im Wald. Sichtbar und benutzbar nur,
# solange das eigene Lager läuft (jeder Spieler sieht sein Lager – wie bei der Story-Instanz bleibt die
# öffentliche Wiese sonst leer). Ob ein Benutzen zählt, entscheidet der Server über die Lager-Mission.
class_name CampSite
extends Node3D


func _ready() -> void:
	Client.needs_changed.connect(_update)
	Client.quests_changed.connect(_update)
	_update()


func is_shown() -> bool:
	var state: PlayerState = Client.get_state()
	return state != null and state.camp.phase in [CampState.RUNNING, CampState.TEARDOWN]


func _update() -> void:
	var shown: bool = is_shown()
	visible = shown
	for interactable: Node in find_children("*", "Interactable", true, false):
		(interactable as Interactable).enabled = shown
