# Streich-Fenster (E-174): Was macht man an dieser Haustür? Öffnet sich beim Benutzen einer PrankDoor. Wurde man hier erwischt,
# steht stattdessen da, wie man es wiedergutmacht. Das Fenster fragt nur an (Client.prank), der Server entscheidet.
class_name PrankPanel
extends MenuPanel

## Eine Anfrage ist gestellt: Das Fenster soll zugehen, damit man wegrennen kann. move und seconds: Das macht die Figur solange.
signal started(move: StringName, seconds: float)

var _door: PrankDoor = null


func _ready() -> void:
	panel_width = 620.0
	super._ready()
	set_title("Streich spielen")
	Client.pranks_changed.connect(func() -> void:
		if visible:
			refresh())


func open_door(door: PrankDoor) -> void:
	_door = door


func refresh() -> void:
	clear_content()
	if not is_instance_valid(_door):
		return
	var view: Dictionary = Client.get_pranks()
	var debt: String = view.get("debt", "")
	if not debt.is_empty():
		_show_debt(debt == String(Client.path_of(_door)), GameData.get_prank(view.get("debt_prank", "")))
		return
	add_content(make_label(tr("Danach kommt jemand heraus. Renn weg – oder versteck dich in der Nähe: Wer zuschaut und nicht gesehen wird, schafft einen Meisterstreich."), 16))
	var inventory: Inventory = Client.get_state().inventory
	for prank: PrankData in GameData.get_pranks(PrankData.Target.HOUSE):
		var button := Button.new()
		button.name = prank.id
		button.text = tr(prank.display_name)
		if prank.item != null:
			button.text += " (%s)" % (tr("%d × %s, du hast %d") % [prank.item_count, tr(prank.item.display_name), inventory.count(prank.item.id)])
			button.disabled = not inventory.has(prank.item.id, prank.item_count)
		button.pressed.connect(_ask.bind("play", [Client.path_of(_door), prank.id], prank.work_move, prank.work_seconds))
		add_content(button)
		add_content(make_label(tr(prank.description), 14))
	var progression: Progression = Client.get_state().progression
	add_content(make_label(tr("Geglückte Streiche: %d · Meisterstreiche: %d") % [
		progression.get_stat(PrankService.STAT_DONE), progression.get_stat(PrankService.STAT_MASTER)], 14))


func _show_debt(is_here: bool, prank: PrankData) -> void:
	if not is_here or prank == null:
		add_content(make_label(tr("Du wurdest an einer anderen Tür erwischt. Mach es zuerst dort wieder gut."), 16))
		return
	add_content(make_label(tr("Hier wurdest du erwischt. Bring es in Ordnung, dann ist alles vergessen."), 16))
	var button := Button.new()
	button.name = "MakeGood"
	button.text = tr(prank.make_good_text)
	button.pressed.connect(_ask.bind("make_good", [Client.path_of(_door)], prank.make_good_move, prank.make_good_seconds))
	add_content(button)


func _ask(action: String, args: Array, move: StringName, seconds: float) -> void:
	Client.prank(action, args)
	started.emit(move, seconds)
	close_requested.emit()
