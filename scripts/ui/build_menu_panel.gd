# Baumenü (Taste B): alle Baupläne als kleine Bilder. Wie die Bilder und das Feld darunter funktionieren, steht in TilePanel.
# Klick auf ein Bild startet die Vorschau (BuildPlacer an der Spielerfigur), wenn alles da ist.
class_name BuildMenuPanel
extends TilePanel

## Wird gesendet, wenn ein Bauplan gewählt wurde. Das HUD startet damit die Vorschau.
signal building_chosen(building: BuildingData)

# Wo die Figur steht: Danach richtet sich, was es zu bauen gibt.
var _place: BuildPlace.Kind = BuildPlace.Kind.OPEN


func _ready() -> void:
	super()
	set_title("Bauen")


func refresh() -> void:
	clear_content()
	var figure := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Player
	_place = BuildPlace.at(get_tree(), Client.get_state(), figure.global_position) if figure != null else BuildPlace.Kind.OPEN
	add_content(make_label(BuildPlace.hint(_place), 14))
	add_tiles(_sorted_buildings())


func _start_text() -> String:
	return "Bauen"


func _hint() -> String:
	if InputMode.is_touch:
		return "Tippe auf ein Bild: Dann siehst du, was der Bau braucht."
	return "Fahr mit der Maus über ein Bild oder tippe auf «i»: Dann siehst du, was der Bau braucht."


func _picture_of(entry: Resource) -> Control:
	return IconView.create((entry as BuildingData).icon, ICON_SIZE)


func _start(entry: Resource) -> void:
	building_chosen.emit(entry as BuildingData)


func _fill_info(entry: Resource) -> void:
	var building := entry as BuildingData
	_info.add_child(make_label(building.display_name, 19))
	_info.add_child(make_label(building.description, 14))
	if building.is_project():
		_info.add_child(make_label(tr("Baustelle in %d Etappen – das Material bringt ihr nach und nach:") % building.stages.size(), 14))
	if building is HomePlotData and _has_all_plots(building as HomePlotData):
		_info.add_child(make_label(tr("Du hast schon %d Grundstücke, mehr gibt es nicht. Umziehen kannst du im Heim-Fenster des Grundstücks.") \
			% GameData.home_config.max_home_plots, 14))
	elif building is HomePlotData and _moves_plot(building as HomePlotData):
		_info.add_child(make_label("Dein Grundstück steht schon. Mit «Bauen» ziehst du damit um – das kostet nichts." if InputMode.is_touch
			else "Dein Grundstück steht schon. Ein Klick aufs Bild zieht damit um – das kostet nichts.", 14))
		if (building as HomePlotData).kind == HomePlotData.Kind.HOME:
			_info.add_child(make_label("Ein zweites Grundstück gibt es, sobald dieses Heim ganz ausgebaut ist (Heim-Fenster, Ausbau).", 14))
	else:
		var needed: Dictionary = _needed_material(building)
		var reason: String = _club_problem(building)
		if building is HomePlotData and HomeService.plot_of(get_tree(), _plot_owner(building as HomePlotData)) != null:
			_info.add_child(make_label("Dein Eigenheim ist ganz ausgebaut: Du darfst ein zweites Grundstück abstecken. Es kostet mehr als das erste.", 14))
		if not reason.is_empty():
			_add_missing(reason)
		_info.add_child(make_materials(needed, _owned_material(needed, building), not building.is_project()))
	_add_skill(building.required_skill, building.required_level)
	if not building.anchor_hint.is_empty():
		_info.add_child(make_label(building.anchor_hint, 14))
	if building.is_for_camp() and not building.is_free() and not building.is_camp_site:
		_info.add_child(make_label("Lagerbau: nur rund um dein Lager, solange es läuft. Am Schluss baust du ihn ab und bekommst alles zurück.", 14))


## Bauplan, dessen Angaben gerade zu sehen sind (null = keiner).
func shown_building() -> BuildingData:
	return _shown as BuildingData


## Reicht alles, um diesen Bau zu beginnen? Der Server prüft es beim Bauen noch einmal.
func can_start(entry: Resource) -> bool:
	var building := entry as BuildingData
	if building is HomePlotData and _has_all_plots(building as HomePlotData):
		return false
	if building is HomePlotData and _moves_plot(building as HomePlotData):
		return true
	return _has_skill(building) and _club_problem(building).is_empty() and _costs_of(building).all(func(cost: ItemAmount) -> bool:
		return _owned(cost.item.id, building) >= cost.amount)


func _sorted_buildings() -> Array:
	var buildings: Array = GameData.get_all_buildings().filter(func(building: BuildingData) -> bool:
		return BuildPlace.offers(_place, building, Client.get_state().camp))
	buildings.sort_custom(func(a: BuildingData, b: BuildingData) -> bool:
		if a.is_camp_site != b.is_camp_site:
			return a.is_camp_site  # wer ein Lager hat, sucht zuerst das
		if a.is_free() != b.is_free():
			return b.is_free()  # was es nur hier gibt, steht vorne
		return a.display_name < b.display_name)
	return buildings


# Zieht man mit diesem Bild um (kostenlos), statt ein neues Grundstück abzustecken?
func _moves_plot(data: HomePlotData) -> bool:
	return HomeService.plot_to_move(get_tree(), data.kind, _plot_owner(data)) != null


# Hat man schon alle Grundstücke, die es gibt? Dann zieht man im Heim-Fenster des einzelnen Grundstücks um.
func _has_all_plots(data: HomePlotData) -> bool:
	return not _moves_plot(data) and not HomeService.may_add_plot(get_tree(), data.kind, _plot_owner(data))


func _plot_owner(data: HomePlotData) -> String:
	if data.kind == HomePlotData.Kind.HOME:
		return Permissions.player_owner(Client.get_state().account_id)
	var department: Department = Client.get_department()
	return Permissions.department_owner(department.id) if department != null else "-"


# Kosten zum Beginnen: beim Grundstück hängen sie davon ab, das wievielte es ist.
func _costs_of(building: BuildingData) -> Array[ItemAmount]:
	if building is HomePlotData:
		return HomeService.stake_costs(get_tree(), building as HomePlotData, _plot_owner(building as HomePlotData))
	return building.costs


# Was dem Pfadiheim noch im Weg steht: keine Abteilung, falsche Rolle oder zu wenig in der Vereinskasse.
func _club_problem(building: BuildingData) -> String:
	var data := building as HomePlotData
	if data == null or data.kind != HomePlotData.Kind.CLUB:
		return ""
	var department: Department = Client.get_department()
	if department == null:
		return "Ein Pfadiheim baut man nur als Abteilung. Gründe eine oder tritt einer bei – an der Abteilungstafel."
	var role: RoleData = GameData.get_role(department.role_of(Client.get_state().account_id))
	if role == null or not role.can_choose_plot:
		return "Den Platz fürs Pfadiheim bestimmt die Leitung eurer Abteilung."
	if department.cash < data.cash_cost:
		return tr("Vereinskasse: %d von %d Batzen. Alle können bei der Vereinskiste einzahlen.") % [department.cash, data.cash_cost]
	return ""


# Fürs Pfadiheim zählt auch, was in der Vereinskiste liegt.
func _owned(item_id: String, building: BuildingData) -> int:
	var count: int = Client.get_state().inventory.count(item_id)
	var data := building as HomePlotData
	if data != null and data.kind == HomePlotData.Kind.CLUB and Client.get_department() != null:
		count += int(Client.get_department().storage.get(item_id, 0))
	return count


func _has_skill(building: BuildingData) -> bool:
	return Client.get_state().progression.has_skill(building.required_skill, building.required_level)


# Gegenstand-Id → Menge, für einfache Bauten und für alle Etappen zusammen.
func _needed_material(building: BuildingData) -> Dictionary:
	if building.is_project():
		return building.total_stage_costs()
	var needed: Dictionary = {}
	for cost: ItemAmount in _costs_of(building):
		needed[cost.item.id] = cost.amount
	return needed


func _owned_material(needed: Dictionary, building: BuildingData) -> Dictionary:
	var owned: Dictionary = {}
	for item_id: String in needed:
		owned[item_id] = _owned(item_id, building)
	return owned
