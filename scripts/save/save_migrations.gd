# Bringt alte Spielstände auf die aktuelle Version (Persistenzmodell, Abschnitt 7 «Alte Version laden»).
#
# Wenn sich das Speicherformat ändert:
#   1. SaveStore.SAVE_VERSION um 1 erhöhen,
#   2. hier eine Funktion _from_<alt>_to_<neu> schreiben und in migrate() eintragen,
#   3. einen Test mit einer alten Beispieldatei ergänzen (tests/unit/test_save_store.gd).
class_name SaveMigrations
extends RefCounted


## Gibt die Daten in der aktuellen Version zurück. Ist der Stand NEUER als dieses Spiel, kommt {}
## zurück – dann darf nicht gespeichert werden, sonst ginge der neuere Stand verloren.
static func migrate(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return data
	var version: int = int(data.get("save_version", 1))
	if version > SaveStore.SAVE_VERSION:
		return {}
	var migrated: Dictionary = data.duplicate(true)
	# Beispiel für später:
	# if version < 2:
	# 	migrated = _from_1_to_2(migrated)
	migrated["save_version"] = SaveStore.SAVE_VERSION
	return migrated


## Ist dieser Stand neuer, als dieses Spiel versteht?
static func is_too_new(data: Dictionary) -> bool:
	return int(data.get("save_version", 1)) > SaveStore.SAVE_VERSION
