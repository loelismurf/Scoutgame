# Prüft «Spiel verlassen» mit echten Szenenwechseln (geht in GUT nicht, dort gehört die Hauptszene dem Test).
# Ablauf: allein spielen → verlassen → Testwelt → verlassen → Figur ändern → weiterspielen → verlassen → als Host spielen → Figur im Spiel ändern →
# verlassen → beitreten versuchen → verlassen. Ergebnis: «VERLASSEN-TEST BESTANDEN» und Exit-Code 0.
#
#   godot --headless --path . res://tests/leave_probe.tscn -- --no-ecamp
# Ohne --headless läuft es mit Fenster und Ladebild.
extends Node

const MENU_SCENE: String = "res://scenes/ui/start_menu.tscn"
const ROOT: String = "user://test_leave"
const PROFILE: String = "user://test_leave_profile.json"
const PORT: int = 24697
const MAX_SECONDS: float = 60.0

var _failures: int = 0


func _ready() -> void:
	# Hängt an der Wurzel, damit die Szenenwechsel es nicht mitnehmen.
	get_parent().remove_child.call_deferred(self)
	_start.call_deferred(get_tree())


func _start(tree: SceneTree) -> void:
	tree.current_scene = null
	tree.root.add_child(self)
	SaveSession.root_override = ROOT + "/%d" % Time.get_ticks_usec()
	ClientProfile.path_override = PROFILE
	ClientProfile.delete()
	ClientProfile.set_look(GameData.default_look)
	ClientProfile.set_player_name("Fuchs")
	ClientProfile.set_owns_rondo(false)  # sonst fragt das Startmenü zuerst danach
	tree.change_scene_to_file(MENU_SCENE)
	await _run()
	ClientProfile.delete()
	print("VERLASSEN-TEST BESTANDEN" if _failures == 0 else "VERLASSEN-TEST: %d Fehler" % _failures)
	tree.quit(0 if _failures == 0 else 1)


func _run() -> void:
	(await _menu())._on_solo_pressed()
	await _world()
	var fibers: int = Client.get_state().inventory.count("fasern") + 3
	Client.get_state().inventory.add("fasern", 3)
	await _leave()
	_check(Network.mode == Network.Mode.NONE, "Nach dem Verlassen läuft kein Spiel mehr")
	_check(Server.get_player_ids().is_empty(), "Der Server hat den alten Stand vergessen")

	var menu: StartMenu = await _menu()
	menu._on_tests_pressed()
	await _world()
	_check(Client.get_state().inventory.count("fasern") == 0, "Testwelt: frischer Stand, nicht der echte")
	Client.get_state().inventory.add("stein", 5)
	var player := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Player
	TestWorld.run(player, TestWorld.get_setup("hase"))
	_check(ChaseRound.current != null, "Fangtest läuft")
	await _leave()
	_check(ChaseRound.current == null, "Fangtest endet mit dem Spiel")

	menu = await _menu()
	_check(SaveSession.enabled and not TestWorld.is_active, "Nach der Testwelt gilt wieder der echte Spielstand")
	menu._on_look_pressed()
	_check(_change_hair(menu._look_panel), "Figur im Startmenü ändern")
	menu._on_solo_pressed()
	await _world()
	_check(Client.get_state().inventory.count("fasern") == fibers, "Weiterspielen: Rucksack ist gespeichert")
	_check(Client.get_state().inventory.count("stein") == 0, "Aus der Testwelt kommt nichts mit")
	await _leave()

	menu = await _menu()
	_check(Network.start_host(PORT).is_empty(), "Server starten")
	menu._enter_game()
	await _world()
	_check(Client.get_state().inventory.count("fasern") == fibers, "Als Host derselbe Spielstand")
	var hud := get_tree().current_scene.get_node("HUD") as Hud
	(hud.get_node("%PauseMenuPanel") as PauseMenuPanel).look_requested.emit()
	_check(_change_hair(hud.get_open_panel() as LookPanel), "Figur als Host im Spiel ändern")
	await _leave()
	_check(not Network.is_online(), "Der Server ist geschlossen")

	menu = await _menu()
	# Am Port hört etwas zu, das nie antwortet. Sonst meldet Linux sofort «niemand da», und das Spiel ist schon zurück im Startmenü.
	var silent := PacketPeerUDP.new()
	_check(silent.bind(PORT, "127.0.0.1") == OK, "Der Port ist wieder frei")
	menu.show_page(StartMenu.PAGE_TOGETHER)
	menu._address_edit.text = "127.0.0.1"
	menu._port_spin.value = PORT
	menu._on_join_pressed()
	await _world(false)  # dort antwortet niemand, das Ladebild würde lange warten
	_check(Network.mode == Network.Mode.CLIENT, "Nach dem Verlassen anderswo beitreten")
	await _leave()
	await _menu()
	silent.close()
	_check(Network.mode == Network.Mode.NONE, "Auch als Gast kann man verlassen")


# Wählt eine andere Frisur, schliesst das Fenster und schaut nach, ob sie im Profil steht.
func _change_hair(panel: LookPanel) -> bool:
	if panel == null or not panel.is_visible_in_tree():
		return false
	panel._show_hair()
	var before: String = ClientProfile.get_look().hair
	for button: Node in panel._choices.find_children("*", "Button", true, false):
		(button as Button).button_pressed = true
		(button as Button).pressed.emit()
		if panel.get_look().hair != before:
			break
	panel.close_requested.emit()
	return ClientProfile.get_look().hair != before


func _leave() -> void:
	var pause := get_tree().current_scene.get_node("HUD/%PauseMenuPanel") as PauseMenuPanel
	pause.refresh()
	(pause.find_child("LeaveButton", true, false) as Button).pressed.emit()
	await _menu()


func _menu() -> StartMenu:
	await _wait_for(func() -> bool: return get_tree().current_scene is StartMenu, "Startmenü")
	return get_tree().current_scene as StartMenu


func _world(waits_for_loading: bool = true) -> void:
	await _wait_for(func() -> bool:
		return get_tree().current_scene != null and get_tree().current_scene.is_in_group(&"main_scene"), "Welt")
	if waits_for_loading:  # nur mit Fenster gibt es ein Ladebild
		await _wait_for(func() -> bool: return not get_tree().root.has_node(^"LoadingScreen"), "Ende des Ladebilds")
		var intro := get_tree().current_scene.get_node_or_null(^"ArrivalIntro") as ArrivalIntro
		if intro != null:  # Während der Einleitung sind alle Menüs ausgeblendet. Eine Taste überspringt sie.
			var key := InputEventKey.new()
			key.keycode = KEY_SPACE
			key.pressed = true
			intro._input(key)
	for i: int in 30:
		await get_tree().physics_frame


func _wait_for(condition: Callable, what: String) -> void:
	var latest: int = Time.get_ticks_msec() + int(MAX_SECONDS * 1000.0)
	while Time.get_ticks_msec() < latest:
		if condition.call():
			return
		await get_tree().process_frame
	push_error("%s erscheint nicht." % what)
	print("VERLASSEN-TEST: %s erscheint nicht." % what)
	get_tree().quit(1)


func _check(ok: bool, text: String) -> void:
	print("%s %s" % ["OK    " if ok else "FEHLER", text])
	if not ok:
		_failures += 1
