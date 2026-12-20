# Lagervorlagen-Export (Block E): Die aktuelle Planung als eigene Vorlage speichern – im eCamp-Format (JSON)
# im Benutzerordner (user://camp_templates/). So kann man ein Lager aus dem Lagerplaner auch im Solo-Spiel
# ohne Server spielen. Läuft auf dem eigenen Rechner (wie ein Spielstand), nicht auf dem Spielserver.
class_name CampExport
extends RefCounted

const ID_PREFIX: String = "eigen_"


## Speichert «template» mit «program» als Programmvorschlag. Gibt die neue Vorlage zurück (null bei Fehler).
## register = true: sofort an der Tafel wählbar (im Solo-Spiel; als Gast kennt der Server die Datei nicht).
static func export_plan(template: CampTemplate, program: Array, register: bool,
		dir_path: String = GameData.CAMP_EXPORTS_DIR) -> CampTemplate:
	if template == null or program.is_empty():
		return null
	var data: Dictionary = template.to_dict()
	data["id"] = _free_id(template.id, dir_path)
	data["source"] = CampTemplate.SOURCE_EXPORT
	data["ecampCampId"] = ""
	var entries: Array = []
	for block: Dictionary in program:
		entries.append({"activity": block["activity"], "day": block["day"], "slot": block["slot"]})
	data["scheduleEntries"] = entries
	DirAccess.make_dir_recursive_absolute(dir_path)
	var file := FileAccess.open(dir_path.path_join(String(data["id"]) + ".json"), FileAccess.WRITE)
	if file == null:
		push_error("CampExport: %s nicht schreibbar." % dir_path)
		return null
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	var exported: CampTemplate = CampTemplate.from_dict(data, GameData.camp_mapping)
	if register:
		GameData.register_camp_template(exported)
	return exported


# Freie ID «eigen_<vorlage>_<n>» (eine Vorlage kann mehrmals exportiert werden).
static func _free_id(template_id: String, dir_path: String) -> String:
	var base: String = template_id.trim_prefix(ID_PREFIX)
	var regex := RegEx.create_from_string("_\\d+$")
	if template_id.begins_with(ID_PREFIX):
		base = regex.sub(base, "")
	var number: int = 1
	while FileAccess.file_exists(dir_path.path_join("%s%s_%d.json" % [ID_PREFIX, base, number])) \
			or GameData.get_camp_template("%s%s_%d" % [ID_PREFIX, base, number]) != null:
		number += 1
	return "%s%s_%d" % [ID_PREFIX, base, number]
