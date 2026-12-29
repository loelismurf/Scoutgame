# Wo baut man was? Das Baumenü zeigt nur, was am Ort der Figur geht:
#   auf eigenem Grund    alles für Grundstück und Heim: Bank, Feuerstelle, Waldhütte, Nähtisch; dazu das Heim-Fenster
#   beim eigenen Lager   Lagerbauten
#   sonst                die Grundstücke, das Baumhaus (steht an seinem Baum) und, solange ein Lager läuft, der Lagerplatz
# Wofür ein Bau ist, steht in seiner Datei (data/buildings/*.tres → allowed_in). Der Server prüft den Ort noch einmal.
class_name BuildPlace
extends RefCounted

enum Kind { OPEN, CAMP, HOME }


static func at(tree: SceneTree, state: PlayerState, position: Vector3) -> Kind:
	var plot: HomePlot = HomePlot.at(tree, position)
	if plot != null and HomeService.may_build(plot, state.account_id):
		return Kind.HOME
	var department: Department = Client.get_department()
	for zone: BuildZone in tree.get_nodes_in_group(BuildZone.GROUP):
		if department != null and department.plot_id == zone.plot_id and zone.contains_point(position):
			return Kind.HOME
	if state.camp.phase == CampState.RUNNING and CampGround.is_in_reach(state.camp, position):
		return Kind.CAMP
	return Kind.OPEN


## Gehört dieser Bau an diesem Ort ins Baumenü?
static func offers(kind: Kind, building: BuildingData, camp: CampState) -> bool:
	if not building.is_for_players():
		return false
	if building.is_camp_site:
		return camp.phase == CampState.RUNNING and camp.host() == null and kind != Kind.HOME
	if building is HomePlotData:
		return kind == Kind.OPEN
	if not building.anchor.is_empty():
		return true
	return building.is_for_camp() if kind == Kind.CAMP else kind == Kind.HOME and (building.is_free() or building.is_for_home())


## Hinweis im Baumenü, was es anderswo gibt.
static func hint(kind: Kind) -> String:
	match kind:
		Kind.CAMP: return "Du bist bei deinem Lager: Hier stellst du Zelte, Lagertor und Fahnenmast auf."
		Kind.HOME: return "Du bist auf eurem Platz: Hier baust du auch, was ins Heim gehört."
	return "Gebaut wird auf eigenem Grund. Steck hier ein Grundstück ab, oder geh auf dein Grundstück, zum Platz deiner Abteilung oder in dein Lager: Dort gibt es mehr Baupläne."
