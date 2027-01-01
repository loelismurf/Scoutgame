# Wartungsbefehle für den Spielstand, ohne Spiel und ohne Fenster (documentation/architecture/persistenz.md):
#   -- --list-backups            vorhandene Sicherungen zeigen
#   -- --restore=2026-12-24      Sicherung dieses Tages zurückspielen (Server vorher beenden)
#   -- --list-accounts           Namen aller Konten zeigen
#   -- --reset-password=Dachs    neues Passwort für dieses Konto auswürfeln (Server vorher beenden)
# Mit «--save-dir=…» für einen anderen Speicherordner. Danach beendet sich das Programm.
class_name SaveCommands
extends RefCounted

const LIST_FLAG: String = "--list-backups"
const RESTORE_FLAG: String = "--restore="
const ACCOUNTS_FLAG: String = "--list-accounts"
const PASSWORD_FLAG: String = "--reset-password="
## Kein passender Befehl dabei: normal weiterfahren.
const NOTHING: int = -1


## Führt einen Wartungsbefehl aus. Gibt den Rückgabewert des Programms zurück (0 = gut, 1 = Fehler) oder NOTHING.
static func run(arguments: PackedStringArray) -> int:
	for argument: String in arguments:
		if argument == LIST_FLAG:
			return _list(SaveStore.new(SaveSession.choose_root()))
		if argument.begins_with(RESTORE_FLAG):
			return _restore(SaveStore.new(SaveSession.choose_root()), argument.trim_prefix(RESTORE_FLAG))
		if argument == ACCOUNTS_FLAG:
			return _list_accounts(SaveStore.new(SaveSession.choose_root()))
		if argument.begins_with(PASSWORD_FLAG):
			return _reset_password(SaveStore.new(SaveSession.choose_root()), argument.trim_prefix(PASSWORD_FLAG))
	return NOTHING


static func _list(store: SaveStore) -> int:
	print("Sicherungen in %s:" % ProjectSettings.globalize_path(store.path(SaveStore.BACKUP_DIR)))
	for day: String in store.list_backups():
		print("  ", day)
	return 0


static func _restore(store: SaveStore, day: String) -> int:
	if _is_in_use(store):
		return 1
	var problem: String = store.restore_backup(day)
	if not problem.is_empty():
		print("FEHLER: ", problem)
		_list(store)
		return 1
	print("Sicherung vom %s zurückgespielt. Der vorherige Stand liegt in %s."
		% [day, ProjectSettings.globalize_path(store.path(SaveStore.BEFORE_RESTORE_DIR))])
	return 0


# Ein laufender Server würde die Änderung beim nächsten Speichern wieder überschreiben.
static func _is_in_use(store: SaveStore) -> bool:
	var seconds: float = (load(SaveSession.CONFIG_PATH) as SaveConfig).autosave_seconds * 2.0
	if not store.is_running(seconds):
		return false
	print("FEHLER: Mit diesem Ordner läuft noch ein Spiel. Bitte zuerst beenden (nach einem Absturz %d Sekunden warten)." % int(seconds))
	return true


static func _list_accounts(store: SaveStore) -> int:
	print("Konten in %s:" % ProjectSettings.globalize_path(store.root))
	for player_name: String in _read_accounts(store).get_names():
		print("  ", player_name)
	return 0


static func _reset_password(store: SaveStore, player_name: String) -> int:
	if _is_in_use(store):
		return 1
	var accounts: AccountBook = _read_accounts(store)
	var identity: ServerIdentity = ServerIdentity.from_dict(store.read_json(ServerIdentity.FILE))
	if identity == null or not accounts.has_name(player_name):
		print("FEHLER: Hier gibt es kein Konto «%s»." % player_name)
		_list_accounts(store)
		return 1
	var password: String = ServerAccess.new().code  # acht zufällige, gut lesbare Zeichen
	accounts.changed.connect(func(change: Dictionary) -> void:
		var now: String = Time.get_datetime_string_from_system(true)
		var entry: Dictionary = {"tx": Uuid.v4(), "time": now}
		entry.merge(change)
		store.append_journal(entry)
		var data: Dictionary = {"save_version": SaveStore.SAVE_VERSION, "saved_at": now}
		data.merge(accounts.to_dict())
		store.write_json(SaveSession.ACCOUNTS_FILE, data))
	accounts.change_secret(accounts.account_of(player_name), AccountBook.derive(password, identity.id(), player_name))
	print("Neues Passwort für «%s»: %s" % [player_name, password])
	print("Bitte nach dem Anmelden im Profil ändern. Alle Geräte dieses Kontos sind abgemeldet.")
	return 0


static func _read_accounts(store: SaveStore) -> AccountBook:
	var accounts := AccountBook.new()
	accounts.load_from_dict(store.read_json(SaveSession.ACCOUNTS_FILE))
	for entry: Dictionary in store.read_journal():
		accounts.apply(entry)
	return accounts
