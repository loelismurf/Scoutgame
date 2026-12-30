# Rollen mit dem Finger: Knöpfe und Rahmen verschlucken normalerweise jede Berührung. In einem Rollbereich voller Knöpfe
# (Pausenmenü, Baumenü) könnte man darum nicht wischen. Mit Touch geben sie die Berührung an den Rollbereich weiter.
# Wischt der Finger, rollt das Fenster, und Godot drückt den Knopf darunter nicht.
#
# InputMode ruft prepare() für jedes neue Element auf, solange mit den Fingern gespielt wird. Regler und Textfelder bleiben, wie sie sind.
class_name TouchScroll
extends RefCounted


static func prepare(node: Node) -> void:
	var scroll := node as ScrollContainer
	if scroll != null:
		scroll.scroll_deadzone = roundi(InputMode.TOUCH_CONFIG.scroll_deadzone)
		return
	if not (node is BaseButton or node is PanelContainer or node is Panel or node is RichTextLabel):
		return
	if node is MorseKey or node is ChordButton or node is AssignBoard.Card:
		return  # hier hält oder zieht der Finger, das darf nicht zum Rollen werden
	var control := node as Control
	if control.mouse_filter == Control.MOUSE_FILTER_STOP and _is_in_scroll(control):
		control.mouse_filter = Control.MOUSE_FILTER_PASS


## Alles unterhalb eines Knotens vorbereiten.
static func prepare_all(root: Node) -> void:
	prepare(root)
	for child: Node in root.get_children():
		prepare_all(child)


static func _is_in_scroll(control: Control) -> bool:
	var parent: Node = control.get_parent()
	while parent is Control:
		if parent is ScrollContainer:
			return true
		parent = parent.get_parent()
	return false
