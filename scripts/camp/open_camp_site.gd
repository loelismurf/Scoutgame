# Der Lagerplatz eines offenen Lagers (E-146): derselbe Platz wie bei eigenen Lagern (CampSite), aber mit den Leuten des
# Gastgebers und immer an derselben Stelle (CampHostData.site_place).
#
# Besuchen mehrere Personen gleichzeitig ein Lager, stellt der Server für jede einen eigenen Platz auf, denn jede ist in ihrem
# Programm an einer anderen Stelle. Man sieht darum nur den eigenen; die anderen Leute sieht man trotzdem.
class_name OpenCampSite
extends CampSite

var _was_shown: bool = false  # schon einmal entschieden?


func _update() -> void:
	super()
	var mine: bool = is_mine()
	if visible == mine and _was_shown:
		return
	_was_shown = true
	visible = mine
	# Orte (QuestLocation) bleiben wach: Der Server sieht dort auch die Gäste ankommen.
	for type: String in ["StaticBody3D", "Interactable"]:
		for node: Node in find_children("*", type, true, false):
			node.process_mode = Node.PROCESS_MODE_INHERIT if mine else Node.PROCESS_MODE_DISABLED
