# Bildertour: Stellt die Figur an typische Orte, öffnet die Fenster und speichert Bildschirmfotos.
# Hilft beim Prüfen von Grafik und Fenstern (und liefert Bilder für die Dokumentation).
#
# Start (mit Fenster, nicht headless – es braucht echte Grafik):
#   & "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --path . res://tests/visual_tour.tscn -- --out=C:/Pfad/zum/Ordner
# Ohne --out landen die Bilder im Benutzerordner von Godot (user://tour/).
# Mit -- --grafik=ultra (oder hoch, sehr_niedrig …) gilt dieses Grafikprofil; die echten Einstellungen
# bleiben unberührt (eigene Datei user://tour/settings.cfg).
# Mit -- --nur=abteilungen (oder leistung, fangtest, streiche, musik, tauschen, hilfen, foto, sammeln, see, bauen, koop, gelaende, natur, dorf, heim, bauheim, wegmarken, orte, lager, truhe, figuren, bewegungen, tiere, effekte, fenster, licht, geschichte, entdeckungen, kompass, knoten, tagesplan, abbauen, spieltest, ausbildung, anzeige, wege, frei, reiten, ultra, touch, touchlagen, touchspiele, touchtexte) nur diesen
# Teil (schneller beim Prüfen einzelner Fenster).
# Mit -- --groesse=1920x1080 ist das Bild genau so gross, auch wenn der Bildschirm kleiner ist (für vergleichbare Bildraten).
# Mit -- --fps misst die Tour an jedem Aussichtspunkt die Bildrate (ohne VSync, nach dem Nachladen der Welt).
extends Node

const TestPlot = preload("res://tests/integration/helpers/test_plot.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")

var _out_dir: String = "user://tour"
var _main: Node
var _player: Player
var _clock: WorldClock
var _hud: Hud
var _only: String = ""
var _measure_fps: bool = false


func _ready() -> void:
	SaveSession.enabled = false  # die Bildertour soll keinen echten Spielstand anlegen
	var profile_id: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--nur="):
			_only = arg.trim_prefix("--nur=")
		elif arg.begins_with("--grafik="):
			profile_id = arg.trim_prefix("--grafik=")
		elif arg.begins_with("--groesse="):
			var size: PackedStringArray = arg.trim_prefix("--groesse=").split("x")
			get_window().mode = Window.MODE_WINDOWED
			get_window().borderless = true
			get_window().size = Vector2i(int(size[0]), int(size[1]))
			get_window().position = Vector2i.ZERO
		elif arg == "--fps":
			_measure_fps = true
	DirAccess.make_dir_recursive_absolute(_out_dir)
	if not profile_id.is_empty():
		Graphics.settings_path = "user://tour/settings.cfg"
		Graphics.renderer_override_path = "user://tour/graphics_override.cfg"
		DirAccess.make_dir_recursive_absolute("user://tour")
		Graphics.set_profile(profile_id)
	_run.call_deferred()


func _run() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_hud = _main.get_node("HUD")
	var state: PlayerState = Server.get_state(Server.LOCAL_PLAYER_ID)
	# Gleiche Bilder bei jedem Lauf: Uhr auf Mittag anhalten, sonniges Wetter.
	_clock = _main.get_node("World/Clock")
	_clock.paused = true
	_clock.set_time(2, 12.0)
	_clock.force_weather("sonnig")
	(_main.get_node("World/Sky") as SkyController).settle_wetness()
	await _frames(30)
	if _only == "abteilungen":
		await _tour_guilds(state)
		get_tree().quit()
		return
	if _only == "musik":
		await _tour_music(state)
		get_tree().quit()
		return
	if _only == "leistung":
		await _tour_performance()
		get_tree().quit()
		return
	if _only == "fangtest":
		await _tour_chase()
		get_tree().quit()
		return
	if _only == "streiche":
		await _tour_pranks()
		get_tree().quit()
		return
	if _only == "hilfen":
		await _tour_accessibility()
		get_tree().quit()
		return
	if _only == "touch":
		await _tour_touch()
		get_tree().quit()
		return
	if _only == "touchspiele":
		await _tour_touch_games(state)
		get_tree().quit()
		return
	if _only == "touchtexte":
		await _tour_touch_texts()
		get_tree().quit()
		return
	if _only == "touchlagen":
		await _tour_touch_play(state)
		get_tree().quit()
		return
	if _only == "foto":
		await _tour_photo()
		get_tree().quit()
		return
	if _only == "sammeln":
		await _tour_regional_goods()
		get_tree().quit()
		return
	if _only == "see":
		await _tour_lake()
		get_tree().quit()
		return
	if _only == "bauen":
		await _tour_projects(state)
		get_tree().quit()
		return
	if _only == "spieltest":
		await _tour_playtest()
		get_tree().quit()
		return
	if _only == "ausbildung":
		await _tour_training()
		get_tree().quit()
		return
	if _only == "anzeige":
		await _tour_display()
		get_tree().quit()
		return
	if _only == "reiten":
		await _tour_riding(state)
		get_tree().quit()
		return
	if _only == "wege":
		await _tour_paths()
		get_tree().quit()
		return
	if _only == "truhe":
		await _tour_chest(state)
		get_tree().quit()
		return
	if _only == "tauschen":
		await _tour_trade(state)
		get_tree().quit()
		return
	if _only == "geschichte":
		await _tour_endless(state)
		get_tree().quit()
		return
	if _only == "koop":
		await _tour_coop(state)
		get_tree().quit()
		return
	if _only == "gelaende":
		await _tour_terrain()
		get_tree().quit()
		return
	if _only == "natur":
		await _tour_nature()
		get_tree().quit()
		return
	if _only == "dorf":
		await _tour_village()
		get_tree().quit()
		return
	if _only == "heim":
		await _tour_scout_hut(state)
		get_tree().quit()
		return
	if _only == "bauheim":
		await _tour_homes(state)
		get_tree().quit()
		return
	if _only == "wegmarken":
		await _tour_waymarks()
		get_tree().quit()
		return
	if _only == "orte":
		await _tour_places()
		get_tree().quit()
		return
	if _only == "gegenstaende":
		await _tour_items(state)
		get_tree().quit()
		return
	if _only == "bewegungen":
		await _tour_moves(state)
		get_tree().quit()
		return
	if _only == "effekte":
		await _tour_effects()
		get_tree().quit()
		return
	if _only == "fenster":
		await _tour_windows(Client.get_state())
		get_tree().quit()
		return
	if _only == "ultra":
		await _tour_ultra()
		get_tree().quit()
		return
	if _only == "licht":
		await _tour_light()
		get_tree().quit()
		return
	if _only == "wandbilder":
		await _tour_wall_pictures()
		get_tree().quit()
		return
	if _only == "tiere":
		await _tour_animals()
		get_tree().quit()
		return
	if _only == "figuren":
		await _tour_figures()
		get_tree().quit()
		return
	if _only == "requisiten":
		await _tour_props()
		get_tree().quit()
		return
	if _only == "lager":
		await _tour_camp_buildings(state)
		get_tree().quit()
		return
	if _only == "kompass":
		await _tour_compass_puzzle(state)
		get_tree().quit()
		return
	if _only == "knoten":
		await _tour_knots()
		get_tree().quit()
		return
	if _only == "tagesplan":
		await _tour_schedules()
		get_tree().quit()
		return
	if _only == "abbauen":
		await _tour_harvest()
		get_tree().quit()
		return
	if _only == "frei":
		await _tour_free_building(state)
		get_tree().quit()
		return
	if _only == "heimfrei":
		await _tour_free_homes(state)
		get_tree().quit()
		return
	if _only == "entdeckungen":
		await _tour_discoveries()
		get_tree().quit()
		return

	await _shot_at("Interactables/Rueegg", Vector3(2, 0.1, 6), "00_angebot_rueegg")
	await _shot_at("Interactables/Eule", Vector3(1.5, 0.1, 4.5), "01_pfadiheim_eule")
	await _shot_at("GatherPoints/Totholz1", Vector3(0, 0.1, 3.0), "02_totholz_wald")

	await _teleport(_node("Interactables/Rueegg").global_position + Vector3(0, 0.1, 1.5))
	var talk: TalkResult = Server.request_talk(Server.LOCAL_PLAYER_ID, _node("Interactables/Rueegg") as Npc)
	Events.dialog_requested.emit(talk)
	await _save("03_dialog_rueegg")
	Server.request_accept_quest(Server.LOCAL_PLAYER_ID, "side_feuerholz")
	_hud.close_panel()

	state.inventory.add("holz", 14)
	state.inventory.add("fasern", 7)
	state.inventory.add("stein", 12)
	state.inventory.add("bretter", 3)
	Server.quests_changed.emit(Server.LOCAL_PLAYER_ID)
	_hud.open_panel(_main.get_node("HUD/Root/Menus/InventoryPanel"))
	await _save("04_rucksack")
	_hud.close_panel()

	_hud.open_panel(_main.get_node("HUD/Root/Menus/JournalPanel"))
	await _save("08_tagebuch")
	_hud.close_panel()

	await _teleport(_node("Interactables/Werkbank").global_position + Vector3(1.4, 0.1, 2.5))
	Events.crafting_requested.emit("werkbank", "Werkbank", null)
	await _save("05_werkbank")
	var crafting: CraftingPanel = _main.get_node("HUD/Root/Menus/CraftingPanel")
	crafting._start(GameData.get_recipe("zeltpflock"))
	await _save("10_sicherheitshinweis")
	_hud.close_panel()

	# Ziel ist jetzt die Eule (Holz bringen): Markierung mit Entfernung von weiter weg.
	await _teleport(Vector3(-2, 0.1, 10))
	await _save("09_markierung")

	_hud.open_panel(_main.get_node("HUD/Root/Menus/BuildMenuPanel"))
	await _save("06_baumenue")
	_hud.close_panel()

	await _teleport((_main.get_node("World") as GameWorld).ground_position(Vector3(16, 0, 12)) + Vector3(0, 0.1, 6))
	(_player.get_node("BuildPlacer") as BuildPlacer).start(GameData.get_building("feuerstelle"))
	await _save("07_bauvorschau")

	(_player.get_node("BuildPlacer") as BuildPlacer).cancel()
	(_hud.get_node("%QuestBanner") as QuestBanner).show_quest(GameData.get_quest("side_feuerholz"))
	await _save("11_quest_banner")

	_hud.open_panel(_main.get_node("HUD/Root/Menus/PauseMenuPanel"))
	await _save("12_pausenmenue")
	_hud.close_panel()
	_hud.open_panel(_main.get_node("HUD/Root/Menus/GraphicsPanel"))
	await _save("20_grafik_einstellungen")
	_hud.close_panel()

	# Orte der Welt (Block C): Figur hinstellen und in eine Richtung schauen lassen.
	await _view(Vector3(24, 0, -10), Vector3(-0.4, 0, 1), "13_aussicht_falkenhuegel")
	await _view(Vector3(0, 0, 84), Vector3(0, 0, 1), "14_lindwil")
	await _view(Vector3(14, 0, 192), Vector3(-0.6, 0, 1), "15_bahnhof")
	await _view(Vector3(-196, 0, -56), Vector3(-0.5, 0, -1), "16_hochsitz_fuchsenwald")
	await _view(Vector3(138, 0, 99), Vector3(1, 0, 0), "17_birkensee")
	await _view(Vector3(12, 0, -100), Vector3(0, 0, -1), "18_wanderweg_berge")
	await _view(Vector3(-252, 0, 31), Vector3(-0.7, 0, 1), "19_fuchsbau")

	# Alltag (Block C): Bäckerei, Gute-Tat-Brett, Laden, Pfadi-Pass.
	await _view(Vector3(-8, 0, 131), Vector3(-1, 0, 0.2), "21_baeckerei")
	await _view(Vector3(9.5, 0, -10.5), Vector3(0, 0, -1), "22_gute_tat_brett")
	await _teleport(_node("Interactables/DeedBoardHeim").global_position + Vector3(0.6, 0.1, 1.0))
	Events.dialog_requested.emit(Server.request_use_board(Server.LOCAL_PLAYER_ID,
		_node("Interactables/DeedBoardHeim") as DeedBoard))
	await _save("23_brett_dialog")
	_hud.close_panel()
	state.progression.add_xp(420, ["natur", "baukunst"] as Array[String])
	state.progression.add_batzen(85)
	Server.count_stat(Server.LOCAL_PLAYER_ID, "good_deeds", 3)
	var shop: ShopPanel = _main.get_node("HUD/Root/Menus/ShopPanel")
	shop.show_shop("baeckerei")
	_hud.open_panel(shop)
	await _save("24_laden")
	_hud.close_panel()
	_hud.open_panel(_main.get_node("HUD/Root/Menus/ProfilePanel"))
	await _save("25_pfadi_pass")
	_hud.close_panel()

	# Tageszeiten und Wetter (Block C).
	_clock.set_time(2, 21.6)
	await _view(Vector3(0, 0, 84), Vector3(0, 0, 1), "26_abendrot_lindwil")
	_clock.set_time(3, 1.0)
	await _view(Vector3(0, 0, 0), Vector3(0, 0, -1), "27_nacht_pfadiheim")
	_clock.set_time(3, 11.0)
	_clock.force_weather("regen")
	(_main.get_node("World/Sky") as SkyController).settle_wetness()
	await _view(Vector3(0, 0, 84), Vector3(0, 0, 1), "28_regen_lindwil")
	_clock.force_weather("nebel")
	(_main.get_node("World/Sky") as SkyController).settle_wetness()
	await _view(Vector3(-40, 0, -20), Vector3(-1, 0, -0.2), "29_nebel_fuchsenwald")

	# Hauptgeschichte (Block C): Story-Instanz «verwildertes Falkennest», Taufe.
	_clock.force_weather("sonnig")
	(_main.get_node("World/Sky") as SkyController).settle_wetness()
	_clock.set_time(3, 12.0)
	var instances: StoryInstances = _node("Instances")
	var spawn: Transform3D = instances.open_for(Server.LOCAL_PLAYER_ID, "falkennest_verwildert",
		WorldPosition.of(_player.global_position), 0.0)
	_player.restore_transform(spawn.origin + Vector3(0.5, 0, 0.5), deg_to_rad(10.0))
	await _frames(40)
	await _save("30_heim_verwildert")
	instances.close_for(Server.LOCAL_PLAYER_ID)
	var naming := TalkResult.new()
	naming.npc_name = "Eule"
	naming.text = "Jetzt bekommst du deinen Pfadinamen."
	naming.choose_pfadiname = true
	await _teleport(_node("Interactables/Eule").global_position + Vector3(0, 0.1, 1.6))
	Events.dialog_requested.emit(naming)
	await _save("31_taufe")
	_hud.close_panel()

	# Minispiele (Block C): Knotentafel, Karte, Kompass.
	await _tour_knots()
	state.inventory.add("kompass", 1)
	state.quest_log.load_from_dict({"active": {"main_3_1": {"step": 1, "progress": 0}}})
	await _view(Vector3(-150, 0, -50), Vector3(-0.9, 0, 0.5), "33_kompass_fuchsenwald")
	await _tour_compass_puzzle(state)
	var map_panel: MapPanel = _main.get_node("HUD/Root/SideMenus/MapPanel")
	_hud.open_panel(map_panel)
	while not map_panel.is_ready():
		await _frames(5)
	await _save("34_karte")
	_hud.close_panel()
	await _tour_schedules()

	# Lager-Durchstich (Block C): Planung an der Tafel, Zelte auf der Lagerwiese.
	await _teleport(_node("Interactables/CampBoardHeim").global_position + Vector3(0.6, 0.1, 1.2))
	Server.camps.request_select(Server.LOCAL_PLAYER_ID, "wochenendlager_falkennest")
	Server.camps.request_suggest(Server.LOCAL_PLAYER_ID)
	state.inventory.add("brot", 1)
	state.inventory.add("seil", 2)
	Events.camp_requested.emit()
	await _save("35_lagerplanung")
	var camp_panel: CampPanel = _main.get_node("HUD/Root/Menus/CampPanel")
	camp_panel.show_tab(CampPanel.TAB_CALENDAR)
	await _save("35b_lagerkalender")
	camp_panel.show_tab(CampPanel.TAB_PLANNER)
	await _save("35c_lagerplaner")
	camp_panel.show_tab(CampPanel.TAB_DUTIES)
	await _save("35d_lager_aemtli")
	camp_panel.show_tab(CampPanel.TAB_BUDGET)
	await _save("35e_lagerbudget")
	camp_panel.show_tab(CampPanel.TAB_PROGRAM)
	_hud.close_panel()
	_tour_stake(state, Vector2(23.5, 47))
	await _view(Vector3(23.5, 0, 33), Vector3(0, 0, 1), "36_lager_wiese")
	Server.camps.ground.leave(Server.LOCAL_PLAYER_ID)
	state.camp.cancel()

	await _tour_guilds(state)
	await _tour_projects(state)
	await _tour_coop(state)

	print("Bilder gespeichert in: ", ProjectSettings.globalize_path(_out_dir))
	get_tree().quit()


# Gemeinsames Bauen (Block D): Waldhütte als Baustelle mit Fenster, dann fertig mit Ehrentafel.
func _tour_projects(state: PlayerState) -> void:
	if state.account_id.is_empty():
		state.account_id = "tour"
	var world: GameWorld = _main.get_node("World")
	var center: Vector3 = world.ground_position(Vector3(-86, 0, 46))
	TestPlot.place(get_tree(), "player:" + state.account_id, center, 12)  # gebaut wird nur auf eigenem Grund (E-155)
	_player.restore_transform(center + Vector3(0, 0.2, -7.5), PI)
	await _frames(20)
	var skills: Array[String] = ["baukunst"]
	while state.progression.skill_level("baukunst") < 4:
		state.progression.add_xp(50, skills)
	Server.request_build(Server.LOCAL_PLAYER_ID, "waldhuette", Transform3D(Basis(), center))
	var site := get_tree().get_nodes_in_group(BuildProject.GROUP).filter(func(project: Node) -> bool:
		return String(project.get_meta(&"building_id")) == "waldhuette")[0] as BuildProject
	for stage_index: int in 2:
		_tour_finish_stage(state, site)
	state.inventory.add("bretter", 6)
	Server.projects.request_donate(Server.LOCAL_PLAYER_ID, site, "bretter", 6)
	_player.restore_transform(center + Vector3(0, 0.2, -7.5), PI)
	await _frames(30)
	await _save("40_baustelle")
	Events.project_requested.emit(site)
	await _save("41_baustelle_fenster")
	_hud.close_panel()
	while not site.is_done():
		_tour_finish_stage(state, site)
	await _frames(20)
	await _save("42_waldhuette_fertig")
	await _tour_large_projects(state, center)


# Aussichtsturm (auf der Wiese) und Baumhaus (am Baumhaus-Baum): halb fertig und fertig.
func _tour_large_projects(state: PlayerState, zone_center: Vector3) -> void:
	var world: GameWorld = _main.get_node("World")
	var skills: Array[String] = ["baukunst"]
	while state.progression.skill_level("baukunst") < 8:
		state.progression.add_xp(200, skills)
	var tower_at: Vector3 = world.ground_position(zone_center + Vector3(-7.5, 0, 1.5))
	var tree: BuildAnchor = _node("Nature/BaumhausBaum1") as BuildAnchor
	var tree_at: Vector3 = tree.global_position
	var tower: BuildProject = await _tour_place(state, "aussichtsturm", Transform3D(Basis(), tower_at), 3)
	await _photo(Vector3(tower_at.x + 3, 1.7, tower_at.z - 13), Vector3(tower_at.x, 3.4, tower_at.z), "43_turm_baustelle")
	await _tour_complete(state, tower)
	await _photo(Vector3(tower_at.x + 3, 1.7, tower_at.z - 13), Vector3(tower_at.x, 4.2, tower_at.z), "44_turm_fertig")
	await _photo(Vector3(tower_at.x + 1.6, 9.9, tower_at.z + 1.6), Vector3(tower_at.x - 3, 9.0, tower_at.z - 14), "45_turm_aussicht")
	# Der Baum schaut nach Süden (+Z), die Leiter steht auf der Westseite.
	var house: BuildProject = await _tour_place(state, "baumhaus", tree.placement(), 2)
	await _photo(Vector3(tree_at.x - 4, 1.7, tree_at.z + 9), Vector3(tree_at.x, 3.6, tree_at.z), "46_baumhaus_baustelle")
	await _tour_complete(state, house)
	await _photo(Vector3(tree_at.x - 4, 1.7, tree_at.z + 9), Vector3(tree_at.x, 4.2, tree_at.z), "47_baumhaus_fertig")


# Baustelle einrichten und einige Etappen bauen. Die Figur steht davor (der Server prüft die Entfernung).
func _tour_place(state: PlayerState, building_id: String, placement: Transform3D, stages_done: int) -> BuildProject:
	_player.restore_transform(placement * Vector3(0, 0.3, -5), 0.0)
	await _frames(10)
	Server.request_build(Server.LOCAL_PLAYER_ID, building_id, placement)
	for node: Node in get_tree().get_nodes_in_group(BuildProject.GROUP):
		if String(node.get_meta(&"building_id")) == building_id:
			for stage_index: int in stages_done:
				_tour_finish_stage(state, node as BuildProject)
			return node as BuildProject
	return null


func _tour_complete(state: PlayerState, site: BuildProject) -> void:
	_player.restore_transform(site.to_global(Vector3(0, 0.3, -5)), 0.0)
	await _frames(10)
	while not site.is_done():
		_tour_finish_stage(state, site)


# Gruppenquests (Block D): Luca als Begleitung, Seilbrücke am Tannbach vorher/nachher, Gruppenfenster.
func _tour_coop(state: PlayerState) -> void:
	var bridge: RopeBridge = _node("RopeBridgeTannbach") as RopeBridge
	var companions: CompanionManager = _node("Companions") as CompanionManager
	if state.progression.get_stat("knot:mastwurf") == 0:
		state.progression.add_stat("knot:mastwurf")
	var luca: Node3D = _node("Interactables/Luca")
	await _teleport(luca.global_position + Vector3(1.5, 0.2, 0))
	companions.request_come(Server.LOCAL_PLAYER_ID, "npc_luca")
	var west: Vector3 = bridge.west_position()
	_player.restore_transform(west + Vector3(-4, 0.2, 3), atan2(-1.0, 0.4))
	await _frames(240)  # Luca holt auf
	await _save("43_seilbruecke_vorher")
	state.inventory.add("seil", 4)
	state.inventory.add("holz", 6)
	await _teleport(west + Vector3(-1.5, 0.2, 0))
	bridge.request_tie(Server.LOCAL_PLAYER_ID)
	companions.companion_of(Server.LOCAL_PLAYER_ID).global_position = bridge.east_position()
	bridge.request_tie(Server.LOCAL_PLAYER_ID)
	await _frames(30)
	_player.restore_transform(west + Vector3(-3, 0.2, 7), atan2(-1.0, 0.9))
	await _frames(40)
	await _save("44_seilbruecke_gebaut")
	_hud._toggle_panel(_hud._group_panel)
	await _save("45_gruppenfenster")
	_hud.close_panel()
	# Chat: Nachrichten, Emote, Sprechblase, offenes Chatfenster mit Schnellchat
	Server.chat.request_send(Server.LOCAL_PLAYER_ID, "local", "Die Brücke hält! Wer kommt rüber?")
	Server.chat.request_quick(Server.LOCAL_PLAYER_ID, "local", 5)
	Server.chat.request_emote(Server.LOCAL_PLAYER_ID, "pfadigruss")
	var box: ChatBox = _hud.get_chat_box()
	box.open()
	box._quick_box.show()
	await _save("46_chat")
	box.close()


func _tour_finish_stage(state: PlayerState, site: BuildProject) -> void:
	var missing: Dictionary = ProjectService.missing_for(site.get_building(), site.get_project())
	for item_id: String in missing:
		state.inventory.add(item_id, missing[item_id])
		Server.projects.request_donate(Server.LOCAL_PLAYER_ID, site, item_id, missing[item_id])
	var stage: int = int(site.get_project()["stage"])
	while not site.is_done() and int(site.get_project()["stage"]) == stage:
		state.needs.load_from_dict({})
		Server.projects.request_work(Server.LOCAL_PLAYER_ID, site)


# Spielerabteilungen (Block D): Gründen mit Logo-Editor, Übersicht, Abteilungswiese mit Wimpel.
func _tour_guilds(state: PlayerState) -> void:
	if state.account_id.is_empty():
		state.account_id = "tour"
	Server.raise_stat(Server.LOCAL_PLAYER_ID, "story_chapter", 3)
	Events.guild_requested.emit(GuildPanel.PAGE_FOUND)
	await _save("37_abteilung_gruenden")
	var guild_panel := _hud.get_open_panel() as GuildPanel
	var settings: Dictionary = guild_panel.draft.duplicate(true)
	settings["name"] = "Pfadi Bergfalken"
	settings["description"] = "Wir lieben Geländespiele."
	settings["tie_colors"] = [0, 4]
	Server.departments.request_found(Server.LOCAL_PLAYER_ID, settings)
	Server.departments.request_choose_plot(Server.LOCAL_PLAYER_ID, "platz_fuchs")
	guild_panel.show_page(GuildPanel.PAGE_OVERVIEW)
	await _save("38_abteilung_uebersicht")
	# Abteilungschronik (Block E): Lager, Bau, Meilenstein – wie sie im Spiel automatisch entstehen.
	var account: String = Server.get_state(Server.LOCAL_PLAYER_ID).account_id
	Server.departments.record_camp(account, "Wochenendlager Falkennest", "Die Spur der Expedition")
	var helpers: Array[String] = [Server.display_name_of(Server.LOCAL_PLAYER_ID), "Luca"]
	Server.departments.record_building(Server.departments.of_account(account).id, "Waldhütte", helpers)
	guild_panel.show_page(GuildPanel.PAGE_LOG)
	await _save("38b_abteilung_chronik")
	# Kleingruppe mit Ziel, Termin, Abstimmung und Einkauf (E-104)
	var life: DepartmentLife = Server.departments.life
	var me: int = Server.LOCAL_PLAYER_ID
	var department: Department = Server.departments.of_account(account)
	guild_panel.show_page(GuildPanel.PAGE_GROUPS)
	await _save("38c_kleingruppe_gruenden")
	life.request_found_subgroup(me, {"name": "Adler", "term": "Fähnli", "symbol": 1, "color": 2})
	life.request_goal(me, department.subgroup_of(account), "gute_taten")
	life.request_weekday(me, department.subgroup_of(account), 5)
	Server.count_stat(me, "good_deeds", 5)
	life.request_event(me, "Bautag", GuildLifePages.unix_for(1, 19))
	life.request_poll(me, "Wohin geht das nächste Lager?", ["Auf die Alp", "An den See"])
	life.request_build_poll(me, "aussichtsturm")
	department.cash = 300
	life.request_spend(me, DepartmentLife.items_to_buy()[0].id, 3)
	for page: Array in [[GuildPanel.PAGE_GROUPS, "38d_kleingruppen"], [GuildPanel.PAGE_CALENDAR, "38e_kalender"], [GuildPanel.PAGE_POLLS, "38f_abstimmungen"]]:
		guild_panel.show_page(page[0])
		await _save(page[1])
	_hud.close_panel()
	await _view(Vector3(-46, 0, 52), Vector3(-0.5, 0, -1), "39_abteilungswiese")
	Server.departments.request_leave(Server.LOCAL_PLAYER_ID)


# Touch-Steuerung (E-159): am Wegkreuz, vor einer Tafel und mit offener Karte. Handyformat: --groesse=1560x720.
func _tour_touch() -> void:
	Accessibility.settings_path = "user://settings_tour.cfg"
	InputMode.set_touch(true)
	for size_choice: float in [1.0, 1.3]:
		Accessibility.set_text_size(size_choice)
		var percent: int = roundi(size_choice * 100)
		await _teleport(Vector3(0, 0.1, 8))
		await _save("touch_%d_gehen" % percent)
		await _teleport(_node("Interactables/KnotTableHeim").global_position + Vector3(0, 0.1, 1.6))
		Client.notified.emit("+2 Holz")
		await _save("touch_%d_benutzen" % percent)
		_hud.open_panel(_hud.find_child("MapPanel", true, false) as MenuPanel)
		await _save("touch_%d_karte" % percent)
		_hud.close_panel()
		await _tour_touch_windows(percent)
	Accessibility.set_text_size(1.0)
	InputMode.set_touch(false)
	await _save("touch_aus")


# Touch-Knöpfe je Situation: Wasser, Pferd, Kanu, Angeln, Beil (130 % Schrift wie auf dem Handy).
func _tour_touch_play(state: PlayerState) -> void:
	Accessibility.settings_path = "user://settings_tour.cfg"
	InputMode.set_touch(true)
	Accessibility.set_text_size(1.3)
	InputMode._is_forced = true  # Tasten, die jemand währenddessen drückt, schalten nicht zurück
	state.account_id = "tour"
	for item_id: String in ["taschenlampe", "angelrute"]:
		state.inventory.add(item_id, 1)
	state.progression.batzen = 5000
	var world: GameWorld = _main.get_node("World")
	await _teleport(Vector3(210, world.streamer.sampler.lake_level_at(210, 95) - _player.config.float_depth, 95))
	await _save("lage_wasser")
	_player.fishing.phase = Fishing.Phase.FIGHT
	_player.fishing.fight = FishFight.new(Accessibility.leisure(), 0.3)
	_player.fishing.phase_changed.emit(Fishing.Phase.FIGHT)
	await _save("lage_angeln")
	_player.fishing.stop()
	Client.boat("rent", ["spiegelsee"])
	var dock: BoatDock = _node("Interactables/KanuSpiegelsee")
	await _teleport(dock.global_position)
	Client.boat("rent", ["spiegelsee"])
	await _frames(20)
	await _save("lage_kanu")
	Client.boat("leave")
	var stable: Node3D = _node("Interactables/Reitstall")
	await _teleport(stable.global_position + stable.global_basis * Vector3(3.4, 0.2, 4.0))
	Server.horses.request_buy(Server.LOCAL_PLAYER_ID, "lindwil/sale/0")
	await _save("lage_pferd_rufen")
	var record: HorseRecord = Server.horses.records_of(state.account_id)[0]
	Server.horses.request_mount(Server.LOCAL_PLAYER_ID, record.id)
	await _frames(20)
	await _save("lage_reiten")
	Server.horses.request_dismount(Server.LOCAL_PLAYER_ID)
	await _teleport(Vector3(0, 0.1, 8))
	for item: String in ["holz", "stein", "bretter", "schnur"]:
		state.inventory.add(item, 12)
	var crafting := _hud.find_child("CraftingPanel", true, false) as CraftingPanel
	crafting.show_station("werkbank", "Werkbank")
	_hud.open_panel(crafting)
	crafting._choose(GameData.get_recipes_for_station("werkbank").filter(crafting.can_start)[0])
	await _frames(5)
	await _save("lage_herstellen")
	var menu := _hud.find_child("BuildMenuPanel", true, false) as BuildMenuPanel
	_hud.open_panel(menu)
	menu._choose(GameData.get_building("feuerstelle"))
	await _frames(5)
	await _save("lage_baumenue")
	_hud.close_panel()
	(_player.get_node("BuildPlacer") as BuildPlacer).start(GameData.get_building("sitzbank"))
	await _frames(10)
	await _save("lage_bauen")
	(_player.get_node("BuildPlacer") as BuildPlacer).cancel()
	var home_placer := _player.get_node("HomePlacer") as HomePlacer
	for element: HomeElementData in GameData.homes.all_elements():
		if element.is_structure():
			home_placer.start_piece(element)
			break
	await _frames(10)
	await _save("lage_heim")
	home_placer.stop()
	var photo: PhotoMode = _main.get_node("PhotoMode")
	photo.start()
	await _frames(10)
	await _save("lage_foto")
	photo.stop()
	Accessibility.set_text_size(1.0)
	InputMode.set_touch(false)


# Hinweise, Fenster «Steuerung» und vertauschte Seiten auf dem Handy.
func _tour_touch_texts() -> void:
	Accessibility.settings_path = "user://settings_tour.cfg"
	InputMode.settings.path = "user://settings_tour.cfg"
	InputMode.settings.reset()
	InputMode.set_touch(true)
	InputMode._is_forced = true
	Accessibility.set_text_size(1.3)
	(_hud.get_node("Root/KeyHints") as KeyHints)._known = []
	(_hud.get_node("Root/KeyHints") as KeyHints).set_process(true)
	await _frames(10)
	await _save("text_hinweis")
	InputMode.settings.set_swapped(true)
	InputMode.settings.set_button_scale(1.3)
	await _save("text_getauscht_gross")
	_hud.open_panel(_hud.find_child("MapPanel", true, false) as MenuPanel)
	await _frames(30)
	await _save("text_getauscht_karte")
	_hud.open_panel(_hud.find_child("ControlsPanel", true, false) as MenuPanel)
	await _save("text_steuerung")
	InputMode.settings.reset()
	_hud.open_guide()
	(_hud.get_open_panel() as GuidePanel).show_page(1)
	await _save("text_anleitung")
	_hud.close_panel()
	Accessibility.set_text_size(1.0)
	await _frames(5)
	await _save("text_hinweis_100")


# Karte und Minispiele auf dem Handy.
func _tour_touch_games(state: PlayerState) -> void:
	Accessibility.settings_path = "user://settings_tour.cfg"
	InputMode.set_touch(true)
	InputMode._is_forced = true
	Accessibility.set_text_size(1.3)
	_hud.open_panel(_hud.find_child("MapPanel", true, false) as MenuPanel)
	await _frames(40)
	await _save("spiel_karte")
	Events.archery_requested.emit(_main.find_children("*", "ArcheryRange", true, false)[0])
	await _frames(20)
	await _save("spiel_bogen")
	await _teleport(_node("Interactables/Leihgitarre").global_position + Vector3(0, 0.2, 1.4))
	state.progression.stats["songs_learned"] = 5
	state.inventory.add("rondo", 1)
	Events.songs_requested.emit()
	await _save("spiel_lieder")
	var panel := _hud.find_child("SongPanel", true, false) as SongPanel
	panel.start(GameData.get_all_songs().filter(func(song: SongData) -> bool: return not song.notes.is_empty())[0])
	await _save("spiel_einfach")
	panel.set_mode(true)
	await _save("spiel_griffe_frei")
	panel.start(GameData.get_song("sternenlager"))
	panel.hold_chord(0)
	await _save("spiel_griffe")
	ClientProfile.path_override = "user://profile_tour.json"  # das echte Profil bleibt, wie es ist
	ClientProfile.set_owns_rondo(true)
	panel.start(GameData.get_song("eine_seefahrt"))  # langes Lied aus dem Buch, nur mit Griffen
	panel.hold_chord(0)
	await _save("spiel_griffe_buch")
	var knots := _hud.find_child("KnotPanel", true, false) as KnotPanel
	_hud.open_panel(knots)
	await _save("spiel_knoten_liste")
	var lesson := _hud.find_child("LessonPanel", true, false) as LessonPanel
	_hud.open_panel(lesson)
	lesson.start(GameData.get_lesson("ue_morsen"))
	await _save("spiel_morsen")
	_hud.close_panel()


# Aufgeklapptes Menü, Chat, Anfrage und die wichtigsten Fenster.
func _tour_touch_windows(percent: int) -> void:
	var popup := _main.get_node("TouchControls/Above/Popup") as TouchMenu
	popup.show()
	await _save("touch_%d_menue" % percent)
	popup.hide()
	var chat: ChatBox = _hud.get_chat_box()
	for line: String in ["Fuchs: Hallo zäme!", "Dachs: Wer kommt mit zum See?", "Fuchs: Ich hole noch Holz."]:
		chat.show_info(line)
	await _save("touch_%d_chat_zu" % percent)
	chat.open()
	await _save("touch_%d_chat_offen" % percent)
	chat.close()
	for panel_name: String in ["InventoryPanel", "JournalPanel", "BuildMenuPanel", "GuildPanel", "PauseMenuPanel", "ControlsPanel", "GuidePanel"]:
		_hud.open_panel(_hud.find_child(panel_name, true, false) as MenuPanel)
		await _save("touch_%d_%s" % [percent, panel_name])
	_hud.close_panel()


# Bedienungshilfen und Rückmeldung (E-108): Fenster in normaler und grösster Schrift
func _tour_accessibility() -> void:
	var size_before: float = Accessibility.text_size
	Accessibility.settings_path = "user://settings_tour.cfg"
	for size_choice: float in [1.0, 1.5]:
		Accessibility.set_text_size(size_choice)
		for panel_name: String in ["AccessibilityPanel", "FeedbackPanel", "GraphicsPanel", "GuildPanel", "AlbumPanel", "MapPanel", "PauseMenuPanel", "SettingsPanel", "ControlsPanel"]:
			var panel := _hud.find_child(panel_name, true, false) as MenuPanel  # die Karte liegt neben den anderen Fenstern
			_hud.open_panel(panel)
			await _frames(10)
			await _save("bh_%d_%s" % [roundi(size_choice * 100), panel_name])
			if panel is ControlsPanel:  # ganz unten stehen die festen Tasten
				panel._frame_scroll.scroll_vertical = 100000
				await _save("bh_%d_%s_unten" % [roundi(size_choice * 100), panel_name])
		_hud.close_panel()
		await _save("bh_%d_spiel" % roundi(size_choice * 100))
	Accessibility.set_text_size(size_before)
	DirAccess.remove_absolute("user://settings_tour.cfg")


# Fotomodus und Album (E-107). Die Bilder der Tour liegen in einem eigenen Ordner und werden danach gelöscht.
func _tour_photo() -> void:
	PhotoAlbum.folder = "user://photos_tour/"
	for herd: AnimalHerd in get_tree().get_nodes_in_group(AnimalHerd.GROUP):
		if herd.data.id == "animal_cow":
			await _teleport(herd.global_position + Vector3(0, 0.5, 6))
			herd.update_now()
			await _frames(30)
			break
	var mode: PhotoMode = _main.get_node("PhotoMode")
	for shot: int in 3:
		mode.start()
		await _frames(5)
		var cow: Node3D = get_tree().get_nodes_in_group(PhotoSubjects.GROUP).filter(func(node: Node) -> bool: return node is Animal and (node as Animal).data.id == "animal_cow")[shot]
		var way: Vector3 = cow.global_position + Vector3.UP * 0.8 - get_viewport().get_camera_3d().global_position
		mode._yaw = atan2(-way.x, -way.z)
		mode._pitch = atan2(way.y, Vector2(way.x, way.z).length())
		mode._zoom(-20.0 * shot)
		await _frames(5)
		await mode.take_photo()
		await _frames(40)
		if shot < 2:
			await _save("fo%d_sucher" % shot)
		mode.stop()
	var panel: AlbumPanel = _main.get_node("HUD/Root/Menus/AlbumPanel")
	_hud.open_panel(panel)
	await _save("fo3_album")
	panel._open_file = PhotoAlbum.entries()[0]["file"]
	panel.refresh()
	await _save("fo4_bild")
	panel._show_page("tiere")
	await _save("fo5_naturkunde")
	for entry: Dictionary in PhotoAlbum.entries():
		PhotoAlbum.remove(entry["file"])


# Sammelgüter der Gebiete (E-106): je eine Stelle, dazu wie viele es im Umkreis von 120 m gibt
func _tour_regional_goods() -> void:
	var field: HarvestField = _main.get_node("World/Harvest")
	var places: Dictionary[String, Vector3] = {"schilf": Vector3(-350, 0, -90), "tannzapfen": Vector3(-180, 0, -10), "heublumen": Vector3(-90, 0, -300),
		"bergkristall": Vector3(60, 0, -310), "harz": Vector3(390, 0, -410)}
	for id: String in places:
		await _teleport((_main.get_node("World") as GameWorld).ground_position(places[id], 0.3))
		await _frames(60)
		var spots: Array[HarvestSpot] = field.spots_near(_player.global_position, 120.0).filter(func(spot: HarvestSpot) -> bool: return spot.data.id == id)
		print("%s: %d Stellen im Umkreis" % [id, spots.size()])
		for number: int in mini(spots.size(), 4):  # mehrere Stellen: Eine allein kann zufällig hinter einem Farn liegen
			var at: Vector3 = spots[number * spots.size() / 4].transform.origin
			await _photo(Vector3(at.x + 1.4, 1.5, at.z + 1.6), Vector3(at.x, 0.3, at.z), "sg_%s_%d" % [id, number])


# Spiegelsee und Kanu (E-105)
func _tour_lake() -> void:
	await _photo(Vector3(-333, 4.0, -138), Vector3(-330, -1.0, -118), "see1_steg")
	await _photo(Vector3(-355, 3.0, -58), Vector3(-374, -1.0, -84), "see2_badeplatz")
	var dock: BoatDock = _main.get_node("World/Interactables/KanuSpiegelsee")
	await _teleport(dock.global_position + Vector3(1, 0.2, 1))
	Client.boat("rent", ["spiegelsee"])
	await _frames(40)
	await _save("see4_kanu_ruhig")
	Input.action_press("move_forward")
	for index: int in 3:
		await _frames(35)
		var here: Vector3 = _player.global_position
		_player.visible = true
		var camera := Camera3D.new()
		_main.add_child(camera)
		camera.look_at_from_position(here + [Vector3(1.5, 1.6, -3.2), Vector3(-3.6, 1.2, -0.6), Vector3(1.6, 1.5, 3.4)][index], here + Vector3(0, 0.6, 0))
		camera.make_current()
		_hud.visible = false
		await _save("see5_paddeln%d" % index)
		_hud.visible = true
		camera.queue_free()
	await _save("see6_fahrt")
	Input.action_release("move_forward")
	Client.boat("leave")


# Endlose Geschichte (E-039): alle Hauptaufgaben erledigt → eine Episode und drei Entdeckungsorte.
# Jeder Ort einmal von nahem und einmal von weitem (Wimpel).
func _tour_endless(state: PlayerState) -> void:
	var all_main: Array[String] = []
	for chapter: StoryChapterData in GameData.get_story_chapters():
		all_main.append_array(chapter.quest_ids)
	state.quest_log.load_from_dict({"completed": all_main})
	Server.start_story(Server.LOCAL_PLAYER_ID)
	_hud.close_panel()
	await _frames(10)
	await _map_shot("e_karte_geruechte")  # Orte noch unentdeckt: Wimpel mit «?»
	var sites: StorySites = _node("StorySites") as StorySites
	var index: int = 0
	for site: Node in sites.get_children():
		if not site is Node3D:
			continue
		var center: Vector3 = (site as Node3D).global_position
		index += 1
		await _view(center + Vector3(6, 0, 6), Vector3(-1, 0, -1), "e%d_ort_nah" % index)
		await _view(center + Vector3(40, 0, 40), Vector3(-1, 0, -1), "e%d_ort_weit" % index)
	# Karte und Tagebuch: einen Ort entdecken und eine erlebte Geschichte eintragen (nur fürs Bild).
	var thread: StoryThread = state.story_thread
	Server.endless.on_location_reached(Server.LOCAL_PLAYER_ID,
		StoryWeaver.discovery_id(thread.seed_value, thread.open_discoveries[0]))
	thread.chronicle.append(GameData.story_weaver.story_title_of(StoryWeaver.episode_id(thread.seed_value, 0)))
	Server.count_stat(Server.LOCAL_PLAYER_ID, "stories_completed")
	Server.quests_changed.emit(Server.LOCAL_PLAYER_ID)
	await _map_shot("e_karte_entdeckt")
	_hud.open_panel(_main.get_node("HUD/Root/Menus/JournalPanel"))
	await _save("e_tagebuch")
	_hud.close_panel()


func _map_shot(file_name: String) -> void:
	var map_panel: MapPanel = _main.get_node("HUD/Root/SideMenus/MapPanel")
	_hud.open_panel(map_panel)
	while not map_panel.is_ready():
		await _frames(5)
	await _save(file_name)
	_hud.close_panel()


# Nur Landschaft: Boden, Wege, Hänge und Berge (zum Vergleichen von Boden-Material und Gelände).
func _tour_terrain() -> void:
	await _view(Vector3(16, 0, 2), Vector3(0, 0, 1), "g1_lager_wiese")
	await _view(Vector3(24, 0, -10), Vector3(-0.4, 0, 1), "g2_aussicht_falkenhuegel")
	await _view(Vector3(12, 0, -100), Vector3(0, 0, -1), "g3_wanderweg_berge")
	await _view(Vector3(-196, 0, -56), Vector3(-0.5, 0, -1), "g4_fuchsenwald")
	await _view(Vector3(138, 0, 99), Vector3(1, 0, 0), "g5_birkensee")
	await _view(Vector3(-120, 0, 45), Vector3(1, 0, 0), "g6_waldweg")



# Pflanzen, Totholz und Steine aus der Nähe (Grafik-Aufträge 3 und 4), Sammelstellen voll und leer.
func _tour_nature() -> void:
	await _photo(Vector3(-118, 1.7, -45), Vector3(-122, 6, -60), "n1_alte_buche")
	await _photo(Vector3(-63, 1.7, -36), Vector3(-66, 1.5, -46), "n2_baumstamm")
	await _photo(Vector3(-228, 1.7, -20), Vector3(-240, 1.0, -30), "n3_waldboden")
	await _photo(Vector3(146, 1.7, 92), Vector3(175, 0.5, 105), "n4_birkensee")
	await _photo(Vector3(4, 1.7, 142), Vector3(-6, 5, 110), "n5_dorfplatz")
	await _photo(Vector3(60, 1.7, -300), Vector3(80, 6, -330), "n6_bergwald")
	await _photo(Vector3(200, 1.7, -40), Vector3(240, 5, 0), "n7_feldgehoelz")
	await _photo(Vector3(12, 1.7, -100), Vector3(0, 6, -150), "n8_wanderweg")
	for point_name: String in ["Totholz1", "Steine1", "Beeren1", "Nesseln1"]:
		var point: GatherPoint = _node("GatherPoints/" + point_name) as GatherPoint
		var from: Vector3 = point.global_position + Vector3(1.6, 0, 2.6)
		var target: Vector3 = point.global_position
		await _photo(Vector3(from.x, 1.7, from.z), Vector3(target.x, 0.4, target.z), "s_%s_voll" % point_name.to_lower())
		point.deplete()
		await _photo(Vector3(from.x, 1.7, from.z), Vector3(target.x, 0.4, target.z), "s_%s_leer" % point_name.to_lower())


# Dorf und Bausatz-Teile aus der Nähe (Grafik-Auftrag 5).
func _tour_village() -> void:
	await _photo(Vector3(13, 1.7, 104), Vector3(22, 1.8, 98), "k1_gemeindehaus")
	await _photo(Vector3(-14, 1.7, 97), Vector3(-19, 1.3, 101), "k1b_laden")
	await _photo(Vector3(-4, 1.7, 119), Vector3(-9, 0.6, 115), "k2_brunnen")
	await _photo(Vector3(-13, 1.7, 119), Vector3(-17, 0.6, 114), "k3_mauer")
	await _photo(Vector3(-20, 1.7, 113), Vector3(-23, 0.6, 109), "k4_gartenzaun")
	await _photo(Vector3(9, 1.7, 214), Vector3(-2, 0.6, 207), "k5_bahnsteig")
	await _photo(Vector3(8, 1.7, 113), _node("Markt/Marktstand").global_position * Vector3(1, 0, 1) + Vector3(0, 1.2, 0), "k7_markt")
	await _photo(Vector3(4, 1.7, 142), Vector3(-6, 5, 110), "k8_dorfplatz")
	await _photo(Vector3(-3, 1.6, 150), Vector3(-13, 1.5, 159), "k9_altersheim")
	await _photo(Vector3(-1, 1.7, 160), Vector3(14, 3, 172), "k10_hotel")
	await _photo(Vector3(10, 1.7, 116), Vector3(23, 2.5, 124), "k11_gasthaus")
	await _photo(Vector3(-13, 1.7, 122), Vector3(-21, 2.2, 128), "k12_baeckerei")


# Pfadiheim (Grafik-Auftrag 7b): verfallen, renoviert, innen und als verwilderter Ort der Geschichte.
func _tour_scout_hut(state: PlayerState) -> void:
	await _photo(Vector3(6, 1.8, -9.5), Vector3(0, 3.2, -24), "h1_verfallen")
	state.quest_log.load_from_dict({"active": {}, "completed": ["main_2_1"]})
	Client.quests_changed.emit()
	await _photo(Vector3(6, 1.8, -9.5), Vector3(0, 3.2, -24), "h2_renoviert")
	await _photo(Vector3(0, 1.9, -22.9), Vector3(0, 1.2, -29), "h3_stube")
	await _photo(Vector3(-3.8, 2.0, -22.8), Vector3(2.5, 1.0, -28.5), "h4_treppe")
	await _photo(Vector3(-3.9, 2.0, -28.9), Vector3(2.4, 0.9, -23.5), "h5_kueche")
	await _photo(Vector3(-3.6, 4.7, -23.2), Vector3(3.5, 3.6, -28.5), "h7_dachstube")
	await _photo(Vector3(1.4, 1.9, -23.0), Vector3(4.3, 2.2, -28.0), "h8_treppe_unten")
	var instances: StoryInstances = _node("Instances")
	var spawn: Transform3D = instances.open_for(Server.LOCAL_PLAYER_ID, "falkennest_verwildert",
		WorldPosition.of(_player.global_position), 0.0)
	_player.restore_transform(spawn.origin + Vector3(0, 0, 0.4), deg_to_rad(10.0))
	await _frames(40)
	await _save("h6_verwildert")
	instances.close_for(Server.LOCAL_PLAYER_ID)


# Pfadiheim und Eigenheim auf Grundstücken im Dorf (E-066): aussen, jedes Geschoss, Vorschau und Fenster.
func _tour_homes(state: PlayerState) -> void:
	var world: GameWorld = _main.get_node("World")
	var sampler: TerrainSampler = world.streamer.sampler
	var village: SettlementPlan = sampler.planner.settlements_in(Rect2(-900, -900, 1800, 1800)).filter(
		func(plan: SettlementPlan) -> bool: return plan.founded_day == 0 and plan.kind == SettlementPlan.Kind.VILLAGE)[0]
	if state.account_id.is_empty():
		state.account_id = "tour"
	var others: Array[HomeRules.Neighbour] = []
	var plots: Array[HomePlot] = []
	for owner_text: String in ["player:" + state.account_id, "player:nachbar1", "player:nachbar2", "player:nachbar3"]:
		var data := GameData.get_building("grundstueck_pfadiheim" if plots.is_empty() else "grundstueck_eigenheim") as HomePlotData
		var placement: Transform3D = _find_land(sampler, village, data, others)
		var plot: HomePlot = Server._spawn_building(get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP), data, placement, Uuid.v4(), owner_text)
		plot.set_project({"stage": 4, "name": "Abteilung Falkenstein" if plots.is_empty() else "Bei Biber", "village": village.id(), "rooms": {}, "store": {"holz": 40},
			"path": Array(others.back().path).map(func(point: Vector2) -> Array: return [point.x, point.y])})
		plots.append(plot)
	for index: int in 3:
		for entry: Array in GameData.homes.blueprints[["pfadiheim", "eigenheim", "huette"][index]].pieces:
			Server.homes._place(plots[index], GameData.homes.get_element(entry[0]), HomeService.blueprint_place(plots[index], entry))
	var plot: HomePlot = plots[0]
	await _teleport(plot.global_position + Vector3(12, 0.5, -12))
	while world.streamer.is_refreshing():
		await _frames(5)
	await _frames(120)
	var turned := Basis(Vector3.UP, plot.global_rotation.y)
	var views: Dictionary[String, Array] = {
		"p01_von_vorn": [Vector3(9, 4, -21), Vector3(0, 3, 0)], "p02_von_hinten": [Vector3(-17, 9, 19), Vector3(0, 3, 0)],
		"p03_eingang": [Vector3(1, 1.7, -3.7), Vector3(1, 0.9, 6)], "p04_essraum": [Vector3(-2.4, 1.9, 1.7), Vector3(-7, 0.7, -3.5)],
		"p05_kueche": [Vector3(-2.4, 1.9, 2.4), Vector3(-7, 0.8, 7.5)], "p06_hoeck": [Vector3(2.4, 1.9, -3.6), Vector3(7, 0.8, 2)],
		"p07_spielzimmer": [Vector3(2.4, 1.9, 2.4), Vector3(7, 0.6, 7.5)], "p08_schlafraum": [Vector3(-3, 4.9, 1.6), Vector3(-7, 3.8, -4)],
		"p09_verkleiden": [Vector3(2.4, 4.9, 1.6), Vector3(7, 3.9, -4)], "p10_bibliothek": [Vector3(2.4, 4.9, 2.4), Vector3(7, 3.7, 7.5)],
		"p11_bad": [Vector3(-2.4, 4.9, 2.4), Vector3(-7, 3.6, 7.5)], "p12_estrich": [Vector3(7.4, 8.0, 3.5), Vector3(-7, 7.2, 1)],
		"p13_keller_werkstatt": [Vector3(-2.4, -1.1, 1.6), Vector3(-7, -2.2, -3.8)], "p14_keller_vorrat": [Vector3(-2.4, -1.1, 2.4), Vector3(-7, -2.2, 7.5)],
		"p15_treppe": [Vector3(-1, 1.7, -3.6), Vector3(0.6, 0.4, 3)], "p16_material": [Vector3(2.4, -1.1, 1.6), Vector3(7, -2.2, -3.8)]}
	for name: String in views:
		await _camera_shot(plot.from_grid(turned * (views[name][0] as Vector3)), plot.from_grid(turned * (views[name][1] as Vector3)), name)
	for index: int in [1, 2, 3]:
		var home: HomePlot = plots[index]
		await _teleport(home.global_position + Vector3(6.5, 0.5, -6.5))
		await _frames(40)
		await _camera_shot(home.from_grid(Basis(Vector3.UP, home.global_rotation.y) * Vector3(7, 4.5, -13)), home.from_grid(Vector3(0, 1.5, 0)), "p2%d_eigenheim" % index)
	await _camera_shot(Vector3(village.center.x, village.height + 65.0, village.center.y + 75.0), Vector3(village.center.x, village.height, village.center.y), "p25_dorf")
	await _teleport(plot.from_grid(turned * Vector3(9, 0.3, -10)))
	Events.home_requested.emit(plot)
	for page: String in HomePanel.PAGES:
		(_hud.get_open_panel() as HomePanel).page = page
		_hud.get_open_panel().refresh()
		await _frames(20)
		await _save("p3_fenster_" + page)
	Events.book_requested.emit("fuchs")
	await _save("p4_bilderbuch")
	Events.book_requested.emit("gruppe")
	await _save("p4_bilderbuch2")
	_hud.close_panel()
	state.inventory.add("holz", 20)
	_player.restore_transform(plot.from_grid(turned * Vector3(9, 0.3, -11)), 0.0)
	var placer := _player.get_node("HomePlacer") as HomePlacer
	placer.start_piece(GameData.homes.get_element("heim_gelaender_latten_warm"))
	await _frames(40)
	await _save("p5_vorschau")
	placer.start_stake(GameData.get_building("grundstueck_eigenheim") as HomePlotData)
	await _frames(40)
	await _save("p5_abstecken")
	placer.stop()


func _find_land(sampler: TerrainSampler, village: SettlementPlan, data: HomePlotData, others: Array[HomeRules.Neighbour]) -> Transform3D:
	for distance: float in range(20.0, 100.0, 4.0):
		for step: int in 24:
			var spot: Vector2 = village.center + Vector2.from_angle(step * TAU / 24.0) * distance
			for turn: int in 4:
				var placement: Transform3D = HomeRules.snap_site(data, Vector3(spot.x, 0, spot.y), turn)
				var site := HomeRules.Site.new()
				site.village = village
				HomeRules.check_land(sampler, data, placement, site, others)
				if not site.path.is_empty():
					others.append(HomeRules.Neighbour.new(HomeRules.site_rect(data, placement), site.path))
					placement.origin.y = site.height
					return placement
	return Transform3D()


# Foto mit freier Kamera an genauen Punkten der Welt.
func _camera_shot(from: Vector3, target: Vector3, file_name: String) -> void:
	var camera := Camera3D.new()
	camera.fov = 65.0
	_main.add_child(camera)
	camera.look_at_from_position(from, target)
	camera.make_current()
	_player.visible = false
	_hud.visible = false
	await _save(file_name)
	_player.visible = true
	_hud.visible = true
	camera.queue_free()


# Wege aus der Nähe: Erdweg, Kiesweg, Ende eines Weges, Dorfstrasse.
# Stall in Lindwil und in einem Dorf im offenen Land, danach ein Ritt in allen Gangarten.
func _tour_riding(state: PlayerState) -> void:
	state.account_id = "tour"
	state.progression.batzen = 5000
	var stable: Node3D = _node("Interactables/Reitstall")
	_teleport(stable.global_position + stable.global_basis * Vector3(3.4, 0.2, 4.0))
	await _frames(60)
	var place: Transform3D = stable.global_transform
	await _camera_shot(place * Vector3(7, 4.5, 14), place * Vector3(-0.5, 1.0, -1), "reiten_01_stall")
	await _camera_shot(place * Vector3(3.5, 2.0, 3.2), place * Vector3(0.6, 1.3, -4), "reiten_02_boxen")
	await _camera_shot(place * Vector3(-3, 2.2, 10.5), place * Vector3(-3, 0.9, 3), "reiten_03_weide")
	Server.horses.request_buy(Server.LOCAL_PLAYER_ID, "lindwil/sale/0")
	var record: HorseRecord = Server.horses.records_of(state.account_id)[0]
	for tack_id: String in ["sattel_vielseitig", "trense_schule", "schabracke_tanne", "satteltaschen"]:
		Server.horses.request_buy_tack(Server.LOCAL_PLAYER_ID, tack_id)
		Server.horses.request_equip(Server.LOCAL_PLAYER_ID, record.id, tack_id)
	await _frames(5)
	var panel := _hud.find_child("StablePanel", true, false) as StablePanel
	for page: String in StablePanel.PAGES:
		panel.open_stable(stable as HorseStable)
		panel.page = page
		_hud.open_panel(panel)
		await _frames(12)
		await _save("reiten_fenster_" + page)
	_hud.close_panel()
	Server.horses.request_mount(Server.LOCAL_PLAYER_ID, record.id)
	_teleport((_main.get_node("World") as GameWorld).ground_position(Vector3(0.5, 0, 30), 0.1))
	_player.get_visual().rotation.y = PI
	await _frames(120)
	await _save("reiten_04_im_sattel")
	Input.action_press("move_forward")
	for gait: String in ["schritt", "trab", "galopp", "renngalopp"]:
		await _frames(150)
		await _save("reiten_05_" + gait)
		Input.action_press("sprint")
		await _frames(2)
		Input.action_release("sprint")
	Input.action_release("move_forward")
	Server.horses.request_dismount(Server.LOCAL_PLAYER_ID)
	await _frames(40)
	await _save("reiten_06_abgestiegen")
	# Ställe in einem Dorf, einem Weiler und einem Alpdorf im offenen Land
	var planner: WildPlanner = (_main.get_node("World") as GameWorld).streamer.sampler.planner
	var plans: Array[SettlementPlan] = planner.settlements_in(Rect2(-2560, -2560, 5120, 5120))
	for kind: SettlementPlan.Kind in SettlementPlan.Kind.values():
		var plan: SettlementPlan = plans.filter(func(entry: SettlementPlan) -> bool: return entry.kind == kind and entry.founded_day == 0)[0]
		var spot := Vector3(plan.stable_place.x, plan.height, plan.stable_place.y)
		var yard := Transform3D(Basis(Vector3.UP, plan.stable_yaw), spot)
		_teleport(yard * Vector3(6, 0.3, 12))
		await _frames(240)
		await _camera_shot(yard * Vector3(13, 10, 22), yard * Vector3(0, 0, -2), "reiten_07_dorf_%d" % kind)


func _tour_paths() -> void:
	await _photo(Vector3(-2, 2.2, -8), Vector3(-8, 0.0, -15), "w1_heim")
	await _photo(Vector3(-30, 1.9, -18.2), Vector3(-42, 0.0, -21), "w2_waldweg")
	await _photo(Vector3(12, 1.8, -100), Vector3(4, 0.0, -112), "w3_wanderweg")
	await _photo(Vector3(1.4, 1.9, 60), Vector3(1.2, 0.0, 50), "w4_vor_dem_dorf")
	await _photo(Vector3(0, 30.0, 60), Vector3(-2, 0.0, 40), "w5_von_oben")


# Pfadi-Pass mit Stufen, Knotentafel, Umsehen-Modus und Infotafel.
func _tour_display() -> void:
	var profile: ProfilePanel = _main.get_node("HUD/Root/Menus/ProfilePanel")
	_hud.open_panel(profile)
	for stage: String in ["wolf", "pfadi"]:
		for badge: BadgeData in GameData.get_all_badges():
			if badge.stage == stage:
				Client.get_state().progression.raise_stat("badge:" + badge.id, 1)
		profile.show_stage(stage)
		await _save("u1_pass_" + stage)
	profile.show_badge("pfadi_samariterei")
	await _save("u2_samariterei")
	_hud.open_panel(_main.get_node("HUD/Root/Menus/KnotPanel"))
	await _save("u3_knoten")
	_hud.close_panel()
	_hud.set_free_look(true)
	await _save("u4_umsehen")
	_hud.set_free_look(false)
	await _photo_near(_node("Interactables/HomeSign"), Vector3(1.0, 1.7, 2.6), 0.9, "u5_infotafel")


# Ausbildung: Anleitung, Übungsposten, Kursfenster, Absperrung, Pfadi-Ecke in einem Dorf und in einem Weiler.
func _tour_training() -> void:
	_hud.open_guide()
	await _save("t1_anleitung")
	(_main.get_node("HUD/Root/Menus/GuidePanel") as GuidePanel).show_page(4)
	await _save("t1_anleitung_ende")
	await _photo_near(_node("Interactables/UebungspostenHeim"), _node("Interactables/UebungspostenHeim").global_basis * Vector3(1.4, 1.8, 4.5), 1.0, "t2_posten_heim")
	var panel: LessonPanel = _main.get_node("HUD/Root/Menus/LessonPanel")
	for shot: Array in [["eh_notfall", 0], ["ue_morsen", 5], ["ue_flaggen", 0], ["ue_flaggen", 4], ["ue_flaggen", 5], ["ue_icao", 1], ["ue_semaphor", 3], ["ue_geheimschrift", 3], ["ue_wegzeichen", 3], ["ds_planung", 2], ["ds_wetter", 2]]:
		var lesson: LessonData = GameData.get_lesson(shot[0])
		panel.open_topic(lesson.topic)
		panel.start(lesson)
		for index: int in shot[1]:
			panel.give_answer(lesson.steps[index].right_answer())
		if shot[1] > 0:
			panel._show_step()
		_hud.open_panel(panel)
		await _save("t3_%s_%d" % shot)
	var morse: LessonData = GameData.get_lesson("ue_morsen")
	_hud.close_panel()
	panel.open_topic(morse.topic)
	panel.start(morse)
	_hud.open_panel(panel)
	for index: int in 5:  # nach dem A und dem N: Merkhilfe mit fettem O
		panel.give_answer(morse.steps[index].right_answer())
		if index >= 3:
			await _save("t3_merkhilfe_%d" % index)
	panel.start(morse)
	panel.give_answer(morse.steps[0].right_answer())
	panel.show_sheet(true)
	panel._show_step()
	await _save("t3_morsekarte_ueben")
	var flags: LessonData = GameData.get_lesson("ue_flaggen")
	panel.start(flags)
	for index: int in 5:
		panel.give_answer(flags.steps[index].right_answer())
	panel._show_step()
	await _save("t3_morsekarte_flaggen")
	panel.start(flags)
	for index: int in 4:
		panel.give_answer(flags.steps[index].right_answer())
	panel._show_step()
	for child: Node in panel._task.get_children():
		if child is LessonPicture:
			child.pick(5)
	await _save("t3_flaggen_anklicken")
	panel.start(GameData.get_lesson("ue_morsen_2"))
	for child: Node in panel._task.get_children():
		if child is MorseSigns:
			child.pick(4)
	await _save("t3_zeichen_anklicken")
	panel.start(morse)
	for index: int in 3:
		panel.give_answer(morse.steps[index].right_answer())
	panel._show_step()
	for child: Node in panel._task.get_children():
		if child is MorseKey:
			child.add_sign(".")
			child.holding.emit("-")
	await _save("t3_selber_morsen")
	var numbers: LessonData = GameData.get_lesson("ue_morsen_zahlen")
	panel.start(numbers)
	for index: int in 4:
		panel.give_answer(numbers.steps[index].right_answer())
	await _save("t3_zahlen_geloest")  # Weg zur 4, grün
	panel._show_step()
	for child: Node in panel._task.get_children():
		if child is MorsePlayback:  # mitten in der 8, dritter Strich leuchtet
			child.start()
			child.set_process(false)
			child._index = 4
			child._enter()
	await _save("t3_zahlen_empfangen")
	panel.start(morse, true)
	await _save("t3_pruefung_start")
	for step: LessonStep in morse.steps.slice(0, 3):
		panel.give_answer(step.right_answer())
	panel._show_step()
	await _save("t3_pruefung")
	for step: LessonStep in morse.steps.slice(3):
		panel.give_answer(step.right_answer())
	Server.raise_stat(Server.LOCAL_PLAYER_ID, LessonData.EXAM_PREFIX + morse.id, 1)  # hier steht kein Posten: Stern von Hand
	await _save("t3_pruefung_ende")
	_hud.close_panel()
	await _photo(Vector3(484, 3.0, -92), Vector3(497, 1.2, -92), "t4_absperrung")
	var planner: WildPlanner = GameWorld.of(self).streamer.sampler.planner
	var seen: Array[SettlementPlan.Kind] = []
	for plan: SettlementPlan in planner.settlements_in(Rect2(-2500, -2500, 5000, 5000)):
		if plan.founded_day > 0 or plan.kind in seen:
			continue
		seen.append(plan.kind)
		await _teleport(Vector3(plan.center.x + 4.0, plan.height + 0.5, plan.center.y + 4.0))
		await get_tree().create_timer(3.0).timeout
		var fire := GameWorld.of(self).find_child("Dorffeuer", true, false) as Node3D
		if fire == null:
			continue
		var middle := Vector3(plan.center.x, fire.global_position.y, plan.center.y)
		await _camera_shot(middle + Vector3(0, 5.0, 0) - (fire.global_position - middle) * 0.3, fire.global_position, "t5_ecke_%d" % plan.kind)
		await _camera_shot(middle + Vector3(0.1, 34.0, 0), middle, "t6_oben_%d" % plan.kind)


# Punkte aus den Spieltests (documentation/spieltests/): Feuerstelle und versunkene Glocke.
func _tour_playtest() -> void:
	var fire: Node3D = _node("Interactables/Feuerschale")
	await _photo_near(fire, Vector3(2.6, 1.7, 3.0), 0.2, "s1_feuerschale")
	await _photo_near(fire, Vector3(6, 2.2, 6), 0.2, "s1_feuerschale_weit")
	var bell := _node("Interactables/Seeglocke") as SunkenBell
	var view: Vector3 = bell.global_basis * Vector3(0.2, 1.2, 1.5)
	await _photo_near(bell, view, 0.6, "s2_glocke_schlamm")
	bell._show_done(true, true)
	await get_tree().create_timer(0.6).timeout
	await _photo_near(bell, view, 0.6, "s2_glocke_wischen")
	await get_tree().create_timer(4.0).timeout
	await _photo_near(bell, view, 0.6, "s2_glocke_sauber")


func _photo_near(node: Node3D, offset: Vector3, height: float, file_name: String) -> void:
	await _teleport(node.global_position + Vector3(offset.x * 1.5, 0.3, offset.z * 1.5))
	await _camera_shot(node.global_position + offset, node.global_position + Vector3(0, height, 0), file_name)


# Wegmarken und Waldorte (Grafik-Auftrag 7c).
func _tour_places() -> void:
	await _photo(Vector3(-46, 4.0, -311), Vector3(-65, 2.0, -336), "o1_alp_sonnenegg")
	await _photo(Vector3(71.5, 2.0, -299), Vector3(68.5, 5.0, -336), "o2_schlucht")
	await _photo(Vector3(52, 2.4, -319), Vector3(80, 0.5, -323), "o3_brueckenruine")
	await _photo(Vector3(137, 3.0, 88), Vector3(160, -1.5, 102), "o4_bootssteg")
	await _photo(Vector3(156, 3.0, 147), Vector3(173, -1.0, 128), "o5_badeplatz")
	await _photo(Vector3(126, 4.0, 143), Vector3(143, 0.0, 132), "o6_volleyball")
	await _photo(Vector3(17, 2.2, 208), Vector3(-2, 1.8, 206), "o7_bahnhof")
	await _photo(Vector3(29, 2.2, 222), Vector3(0, 2.0, 214), "o8_zug")


# Gegenstände (Grafik-Auftrag 9): Icons in Rucksack, Laden und Werkbank, Modelle in der Stube.
func _tour_items(state: PlayerState) -> void:
	for item_id: String in ["holz", "bretter", "stein", "fasern", "seil", "stoff", "naegel", "farbe", "beeren", "apfel",
			"brot", "zopf", "kekse", "beil", "pickel", "saege", "wanderstock", "fackel"]:
		state.inventory.add(item_id, 3 if GameData.get_item(item_id).max_stack > 1 else 1)
	_hud.open_panel(_main.get_node("HUD/Root/Menus/InventoryPanel"))
	await _save("g1_rucksack")
	_hud.close_panel()
	state.progression.add_batzen(60)
	var shop: ShopPanel = _main.get_node("HUD/Root/Menus/ShopPanel")
	shop.show_shop("dorfladen")
	_hud.open_panel(shop)
	await _save("g2_laden")
	_hud.close_panel()
	var crafting: CraftingPanel = _main.get_node("HUD/Root/Menus/CraftingPanel")
	crafting.show_station("werkbank", "Werkbank")
	_hud.open_panel(crafting)
	await _save("g3_werkbank")
	_hud.close_panel()
	await _photo(Vector3(1.3, 1.8, -23.2), Vector3(-1.7, 0.5, -26.6), "g4_stube")


# Figuren (Grafik-Auftrag 10): Leute im Dorf, beim Heim, auf der Alp und am See.
func _tour_figures() -> void:
	await _portrait("Rueegg", "f1_rueegg")
	await _portrait("Eule", "f2_eule")
	await _portrait("Luca", "f3_luca")
	await _portrait("Ayla", "f4_ayla")
	await _portrait("Vreni", "f5_vreni")
	await _portrait("Imhof", "f6_imhof")
	await _portrait("Gisler", "f7_gisler")
	await _portrait("Gubler", "f8_gubler")
	await _portrait("Innkeeper", "f9_wirt")
	await _portrait("StationMaster", "f10_bahnhofvorstand")
	await _portrait("BoatRenter", "f11_bootsverleiher")
	await _portrait("ZbindenKid", "f12_nino")


# Effekte (Grafik-Auftrag 13): Feuer, Rauch, Wolken, Wasserfall, Regen, Spuren und kurze Effekte.
func _tour_effects() -> void:
	var world := _main.get_node("World") as GameWorld
	var effects := world.get_node("Effects") as EffectLayer
	var fire: Node = world.get_node("Interactables/Feuerschale")
	fire.is_lit = true  # nur im Bild, ohne Feuerwache
	fire._apply_state()
	for hour: float in [13.0, 21.5]:
		_clock.set_time(0, hour)
		await get_tree().create_timer(4.0).timeout
		await _photo(Vector3(-5.2, 1.1, -11.6), Vector3(-7, 0.5, -13.5), "e_feuer_%d" % int(hour))
	await _photo(Vector3(3.4, 2.0, -15.8), Vector3(1.9, 1.9, -18.3), "e_laterne")
	await _view(Vector3(0.4, 0, -24.6), Vector3(0, 0, -1), "e_kamin")
	_clock.set_time(0, 11.0)
	await _photo(Vector3(-2, 5.0, 106), Vector3(-26, 6.0, 131), "e_kaminrauch")
	await _free_photo(Vector3(71.5, 2.2, -326), Vector3(68.3, 2.5, -339), "e_wasserfall", 3.0)
	for weather: String in ["sonnig", "leicht_bewoelkt", "bewoelkt"]:
		_clock.force_weather(weather)
		(_main.get_node("World/Sky") as SkyController).settle_wetness()
		await _photo(Vector3(14, 1.7, 40), Vector3(30, 14, -40), "e_wolken_" + weather)
	_clock.force_weather("sonnig")
	(_main.get_node("World/Sky") as SkyController).settle_wetness()
	_clock.set_time(0, 19.6)
	await _photo(Vector3(14, 1.7, 40), Vector3(-40, 14, 10), "e_wolken_abend")
	_clock.set_time(0, 14.0)
	_clock.force_weather("regen")
	(_main.get_node("World/Sky") as SkyController).settle_wetness()
	await _free_photo(Vector3(4, 1.6, 100), Vector3(-1, 0.0, 105), "e_regen_dorfplatz", 1.6)
	await _free_photo(Vector3(150, 1.8, 98), Vector3(156, 0.0, 95), "e_regen_see", 1.6)
	_clock.force_weather("sonnig")
	(_main.get_node("World/Sky") as SkyController).settle_wetness()
	for i: int in 14:
		var forward := Vector3(0.35, 0, -1).normalized()
		var side: Vector3 = forward.cross(Vector3.UP) * (0.11 if i % 2 == 0 else -0.11)
		effects.add_track(Vector3(-41.5, 0, -17.5) + forward * 0.75 * i * 0.6 + side, forward, 0.34, i % 2 as EffectLayer.Track)
	for i: int in 16:
		effects.add_track(Vector3(-39.6 + 0.05 * (i % 2), 0, -18.5 - 0.3 * i), Vector3.FORWARD, 0.09, EffectLayer.Track.DOG if i > 7 else EffectLayer.Track.HOOF)
	await _free_photo(Vector3(-41.4, 1.7, -16.4), Vector3(-40.4, 0, -19.2), "e_spuren", 0.3)
	for effect: StringName in [EffectLayer.DUST, EffectLayer.SPLASH, EffectLayer.LEAVES, EffectLayer.SPARKS]:
		var place: Vector3 = world.ground_position(Vector3(0, 0, 24))
		var camera := Camera3D.new()
		_main.add_child(camera)
		_player.restore_transform(world.ground_position(Vector3(3, 0, 28), 0.1), 0.0)
		camera.global_position = place + Vector3(0.4, 1.0, 2.6)
		camera.look_at(place + Vector3.UP * 0.4)
		camera.make_current()
		_hud.visible = false
		await _frames(5)
		effects.burst(effect, place + Vector3.UP * 0.1)
		await get_tree().create_timer(0.2 if effect != EffectLayer.LEAVES else 0.5).timeout
		var image: Image = get_viewport().get_texture().get_image()
		image.save_png(_out_dir.path_join("e_kurz_%s.png" % effect))
		_hud.visible = true
		camera.queue_free()


# Wie _photo, aber die Kamera steht schon eine Weile da (Regen muss erst fallen).
func _free_photo(from: Vector3, target: Vector3, file_name: String, seconds: float) -> void:
	var world := _main.get_node("World") as GameWorld
	await _teleport(world.ground_position(from + Vector3(0, 0, 6), 0.1))
	var camera := Camera3D.new()
	camera.fov = 60.0
	_main.add_child(camera)
	camera.global_position = world.ground_position(from, from.y)
	camera.look_at(world.ground_position(target, target.y))
	camera.make_current()
	_player.visible = false
	_hud.visible = false
	await get_tree().create_timer(seconds).timeout
	await _save(file_name)
	_player.visible = true
	_hud.visible = true
	camera.queue_free()


# Persönliche Truhen am Pfadiheim und im Dorf, das Fenster dazu und das Fenster «Steuerung».
func _tour_chest(state: PlayerState) -> void:
	await _photo(Vector3(3.5, 2.2, -11.5), Vector3(8.0, 0.8, -17), "t1_truhe_heim")
	await _photo(Vector3(2.5, 2.2, 116.5), Vector3(8.2, 0.6, 118.6), "t2_truhe_dorf")
	for item_id: String in ["holz", "seil", "bretter", "kompass", "beeren", "brot"]:
		state.inventory.add(item_id, 1 if item_id == "kompass" else 24)
	for item_id: String in ["holz", "stein", "stoff", "naegel", "wimpel"]:
		state.chest.add(item_id, 60)
	var chest: Node3D = _node("Interactables/TruheHeim")
	await _shot_at("Interactables/TruheHeim", chest.global_basis.z * 1.5, "t3_vor_der_truhe")
	_hud.open_panel(_main.get_node("HUD/Root/Menus/ChestPanel") as MenuPanel)
	await _save("t4_fenster_truhe")
	_hud.open_panel(_main.get_node("HUD/Root/Menus/ControlsPanel") as MenuPanel)
	await _save("t5_fenster_steuerung")
	_hud.open_panel(_main.get_node("HUD/Root/Menus/PauseMenuPanel") as MenuPanel)
	await _save("t6_pause")


# Schenken und Tauschen mit einem Gast (E-166) und die Quests zu den Etappen im Pfadi-Pass und im Tagebuch (E-167).
func _tour_trade(state: PlayerState) -> void:
	const GUEST: int = 77
	for item_id: String in ["holz", "seil", "bretter", "kompass", "beeren", "brot", "wimpel", "pfadikrawatte"]:
		state.inventory.add(item_id, 1 if item_id in ["kompass", "pfadikrawatte"] else 12)
	await _teleport(Vector3(3, 0.2, 8))
	var sync: PlayerSync = _main.get_node("PlayerSync")
	sync.server_add_player(GUEST, "Dachs", "")
	sync.server_teleport(GUEST, WorldPosition.of(_player.global_position + Vector3(1.5, 0, 0)), 0.0)
	await _frames(10)
	Server.get_state(GUEST).inventory.add("stoff", 5)
	Server.get_state(GUEST).inventory.add("pilze", 9)
	_hud.open_panel(_main.get_node("HUD/Root/Menus/GroupPanel") as MenuPanel)
	await _save("h1_gruppe_in_der_naehe")
	(_main.get_node("HUD/Root/Menus/GroupPanel") as GroupPanel).gift_requested.emit(GUEST, "Dachs")
	await _save("h2_schenken")
	_hud.close_panel()
	Server.trades.request_invite(Server.LOCAL_PLAYER_ID, GUEST)
	Server.asks.request_answer(GUEST, true)
	Server.trades.request_offer(GUEST, "stoff", 3)
	Server.trades.request_offer(Server.LOCAL_PLAYER_ID, "seil", 2)
	Server.trades.request_offer(Server.LOCAL_PLAYER_ID, "beeren", 6)
	Server.trades.request_confirm(GUEST, Server.trades.view_for(GUEST)["revision"])
	await _save("h3_tauschen")
	_hud.close_panel()
	state.quest_log.load_from_dict({"completed": ["main_1_6", "step_wolf1_knoten"], "active": {"step_wolf1_botschaft": {"step": 1, "progress": 1}}})
	state.progression.raise_stat("wissen:sos", 1)
	var pass_panel := _main.get_node("HUD/Root/Menus/ProfilePanel") as ProfilePanel
	_hud.open_panel(pass_panel)
	pass_panel.show_stage("wolf")
	pass_panel.show_badge("wolf_etappe_1")
	await _frames(5)
	pass_panel._scroll.scroll_vertical = 100000
	await _save("h4_pass_etappen_quests")
	_hud.open_panel(_main.get_node("HUD/Root/Menus/JournalPanel") as MenuPanel)
	await _save("h5_tagebuch")


# Fenster mit gemalten Bildern (Grafik-Auftrag 14) und die Schilder an den Häusern.
func _tour_windows(state: PlayerState) -> void:
	_clock.set_time(0, 11.0)
	await _photo(Vector3(-13, 3.2, 128), Vector3(-20, 4.2, 128), "w_schild_baeckerei")
	await _photo(Vector3(-3, 2.5, 214), Vector3(-6.8, 2.0, 208), "w_schild_bahnhof")
	state.quest_log.load_from_dict({"active": {"main_3_1": {"step": 0, "progress": 0}}, "completed": ["main_1_1", "main_1_2", "main_2_1"]})
	Client.quests_changed.emit()
	await _photo(Vector3(2.5, 2.4, -13), Vector3(0, 3.6, -21), "w_schild_falkennest")
	state.progression.add_xp(420, ["natur", "baukunst"] as Array[String])
	state.progression.add_batzen(85)
	for badge: BadgeData in GameData.get_all_badges():
		if badge.order % 3 != 1:
			state.progression.badges.append(badge.id)
	Client.progression_changed.emit()
	await _view(Vector3(3, 0, 92), Vector3(-0.5, 0, 1), "w_anzeige")
	var profile: ProfilePanel = _main.get_node("HUD/Root/Menus/ProfilePanel")
	_hud.open_panel(profile)
	await _save("w_pfadi_pass")
	var scroll := profile.find_children("*", "ScrollContainer", true, false).front() as ScrollContainer
	scroll.scroll_vertical = 10000
	await _frames(3)
	await _save("w_abzeichen")
	profile.show_stage("wolf")
	await _frames(3)
	await _save("w_abzeichen_wolf")
	profile.show_stage("pfadi")
	await _frames(3)
	await _save("w_abzeichen_pfadi")
	state.progression.raise_stat("wissen:unfall", 1)
	state.progression.raise_stat("wissen:wunde", 1)
	profile.show_badge("pfadi_samariterei")
	(profile.find_child("Ask", true, false) as Button).pressed.emit()
	await _frames(3)
	await _save("w_abzeichen_aufgaben")
	profile.show_stage("")
	_hud.close_panel()
	var look_panel: MenuPanel = _main.get_node("HUD/Root/Menus/LookPanel")
	_hud.open_panel(look_panel)
	await _save("w_aussehen_koerper")
	for page: String in ["Haare", "Oberteil", "Kopf"]:
		for button: Node in look_panel.find_children("*", "Button", true, false):
			if (button as Button).text == page:
				(button as Button).button_pressed = true
		await _save("w_aussehen_" + page.to_lower())
	_hud.close_panel()
	_hud.open_panel(_main.get_node("HUD/Root/Menus/JournalPanel"))
	await _save("w_tagebuch")
	_hud.close_panel()
	var map_panel: MapPanel = _main.get_node("HUD/Root/SideMenus/MapPanel")
	_hud.open_panel(map_panel)
	while not map_panel.is_ready():
		await _frames(5)
	await _save("w_karte")
	_hud.close_panel()
	var box: ChatBox = _hud.get_chat_box()
	box.open()
	box._quick_box.show()
	await _save("w_chat")
	box.close()
	var row := HFlowContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.get_node("Root").add_child(row)
	for pattern: int in GameData.logo_parts.patterns.size():
		row.add_child(LogoView.new({"shape": pattern % 4, "pattern": pattern, "symbol": (pattern + 8) % 11, "colors": [pattern % 4, 4, 3]}, 150))
	await _save("w_logos")
	row.queue_free()
	var menu: Control = (load("res://scenes/ui/start_menu.tscn") as PackedScene).instantiate()
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	layer.add_child(menu)
	await _save("w_startmenue")
	layer.queue_free()


# Licht und Atmosphäre (Grafik-Auftrag 2): Wasser, Farbstimmung über den Tag, nasser Boden, Umriss um Benutzbares.
func _tour_light() -> void:
	var sky: SkyController = _main.get_node("World/Sky")
	for shot: Array in [[12.0, "l_see_mittag"], [21.7, "l_see_abend"], [23.5, "l_see_nacht"]]:
		_clock.set_time(0, shot[0])
		sky.update_now()
		await _free_photo(Vector3(150, 3.0, 98), Vector3(200, -4.0, 95), shot[1], 0.5)
	_clock.set_time(0, 11.0)
	await _free_photo(Vector3(157, 1.7, 97), Vector3(166, -1.0, 95), "l_ufer", 0.5)
	for weather: String in ["sonnig", "regen"]:
		_clock.force_weather(weather)
		sky.settle_wetness()
		await _free_photo(Vector3(4, 1.6, 100), Vector3(-1, 0.0, 105), "l_dorfplatz_" + weather, 1.2)
		await _free_photo(Vector3(-60, 1.7, 60), Vector3(-55, 0.0, 50), "l_waldweg_" + weather, 1.2)
	_clock.force_weather("sonnig")
	sky.settle_wetness()
	for spot: Array in [["Interactables/Werkbank", "l_umriss_werkbank"], ["Interactables/Eule", "l_umriss_figur"]]:
		await _shot_at(spot[0], Vector3(0.9, 0.1, 1.1), spot[1])


# Vergleichsorte für das Profil Ultra (E-100): See, Wald, Dorf, Wiese und Himmel bei verschiedenem Licht. Mit --fps auch die Bildrate.
func _tour_ultra() -> void:
	var sky: SkyController = _main.get_node("World/Sky")
	for shot: Array in [
			["u1_see_mittag", 12.0, "sonnig", Vector3(150, 3.0, 98), Vector3(200, -4.0, 95)],
			["u2_see_abend", 21.0, "sonnig", Vector3(150, 2.0, 98), Vector3(200, 6.0, 80)],
			["u3_wald_gegenlicht", 9.0, "sonnig", Vector3(-118, 1.7, -45), Vector3(-90, 7.0, -48)],
			["u4_wiese", 15.0, "leicht_bewoelkt", Vector3(16, 1.7, 2), Vector3(10, 5.0, 40)],
			["u5_dorfplatz_regen", 12.0, "regen", Vector3(4, 1.6, 100), Vector3(-8, 1.0, 120)],
			["u6_dorfplatz", 10.0, "sonnig", Vector3(4, 1.7, 142), Vector3(-6, 5, 110)],
			["u7_waldboden", 13.0, "sonnig", Vector3(-150, 1.3, -60), Vector3(-157, 0.3, -56)],
			["u8_alte_buche", 11.0, "sonnig", Vector3(-110, 1.7, -72), Vector3(-122, 7.0, -60)],
			["u9_ufer", 17.0, "sonnig", Vector3(152, 1.6, 92), Vector3(260, 4.0, 60)]]:
		_clock.set_time(0, shot[1])
		_clock.force_weather(shot[2])
		sky.settle_wetness()
		sky.update_now()
		await _photo(shot[3], shot[4], shot[0])


# Tiere (Grafik-Auftrag 12): jede Herde aus der Nähe, zu ihrer Tageszeit.
func _tour_animals() -> void:
	for node: Node in _main.get_node("World/Tiere").get_children():
		var herd := node as AnimalHerd
		_clock.set_time(0, 19.5 if herd.data.from_hour > herd.data.to_hour else 10.0)
		var watcher: Vector3 = herd.global_position + Vector3(0, 0, herd.radius + 18.0)
		_player.restore_transform((_main.get_node("World") as GameWorld).ground_position(watcher, 0.1), 0.0)
		await _frames(20)
		herd.update_now()
		for animal: Animal in herd.animals():
			animal.data = animal.data.duplicate()
			animal.data.shy_distance = 0.0  # fürs Bild stillhalten
		await get_tree().create_timer(1.5).timeout
		await _animal_photo(herd.animals(), "t_" + String(herd.name).to_snake_case())


# Fotos für die Bilder an der Wand im Heim (E-120). Ausgesuchte Bilder kommen nach documentation/grafik/bilder/wandbilder/,
# daraus baut tools/textures/build_wall_pictures.py die Textur.
func _tour_wall_pictures() -> void:
	for label: Node in _main.find_children("*", "Label3D", true, false):
		(label as Label3D).visible = false
	var sky: SkyController = _main.get_node("World/Sky")
	var set_light: Callable = func(hour: float, weather: String) -> void:
		_clock.set_time(0, hour)
		_clock.force_weather(weather)
		sky.settle_wetness()
		sky.update_now()
	set_light.call(10.0, "leicht_bewoelkt")
	await _photo(Vector3(-46, 4.0, -311), Vector3(-65, 2.0, -336), "berge_a")
	await _photo(Vector3(-20, 6.0, -300), Vector3(-60, 14.0, -420), "berge_b")
	await _photo(Vector3(60, 1.7, -300), Vector3(80, 8, -340), "berge_c")
	set_light.call(16.0, "sonnig")
	await _photo(Vector3(146, 2.4, 92), Vector3(178, 0.0, 104), "see_a")
	await _photo(Vector3(150, 2.0, 98), Vector3(200, 3.0, 80), "see_b")
	set_light.call(9.0, "sonnig")
	await _photo(Vector3(-118, 1.7, -45), Vector3(-90, 7.0, -48), "wald_a")
	await _photo(Vector3(-110, 1.7, -72), Vector3(-122, 5.0, -60), "wald_b")
	for hour: float in [6.4, 6.9]:
		set_light.call(hour, "leicht_bewoelkt")
		await _photo(Vector3(150, 2.0, 98), Vector3(230, 9.0, 98), "sonne_see_%d" % int(hour * 10))
		await _photo(Vector3(16, 1.7, 2), Vector3(60, 7.0, 2), "sonne_wiese_%d" % int(hour * 10))
	set_light.call(11.0, "sonnig")
	for flower: String in ["flowers_alpine", "flowers_meadow"]:
		await _flower_photo(flower)
	await _group_photo()
	await _fox_photo()
	set_light.call(22.0, "sonnig")
	var tent := (load("res://scenes/buildings/camp/tent_2p.tscn") as PackedScene).instantiate() as Node3D
	_main.add_child(tent)
	tent.global_position = (_main.get_node("World") as GameWorld).ground_position(Vector3(110, 0, 40))
	for spot: Array in [[Vector3(0, 0.55, 0), 1.6, 3.0], [Vector3(1.9, 0.5, 1.9), 2.6, 7.0]]:  # Lampe im Zelt, Laterne davor
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.68, 0.36)
		lamp.light_energy = spot[1]
		lamp.omni_range = spot[2]
		tent.add_child(lamp)
		lamp.position = spot[0]
	for turn: int in 4:
		var side: Vector3 = Vector3(0, 0, 5.4).rotated(Vector3.UP, turn * PI / 2.0 + 0.5)
		await _photo(Vector3(110, 1.3, 40) + side, Vector3(110, 1.5, 40), "zelt_%d" % turn)
	tent.queue_free()


# Eine gewachsene Blume (E-119) von ganz nah auf der Wiese.
func _flower_photo(flower: String) -> void:
	var world := _main.get_node("World") as GameWorld
	var place: Vector3 = world.ground_position(Vector3(16, 0, 10))
	var plant := (load("res://assets/models/scans/grown_%s.glb" % flower) as PackedScene).instantiate() as Node3D
	_main.add_child(plant)
	plant.global_position = place
	await _teleport(place + Vector3(0, 0.1, 6))
	for turn: int in 3:
		var camera := Camera3D.new()
		camera.fov = 32.0
		_main.add_child(camera)
		camera.global_position = place + Vector3(0.9, 0.42, 0).rotated(Vector3.UP, turn * 2.1)
		camera.look_at(place + Vector3.UP * 0.24)
		camera.make_current()
		_player.visible = false
		_hud.visible = false
		await _save("blume_%s_%d" % [flower, turn])
		camera.queue_free()
	plant.queue_free()
	_player.visible = true
	_hud.visible = true


# Gruppenfoto vor dem Pfadiheim: Leute aus dem Dorf und vom Pfadiheim nebeneinander.
func _group_photo() -> void:
	var world := _main.get_node("World") as GameWorld
	var middle: Vector3 = world.ground_position(Vector3(3, 0, -9))
	await _teleport(middle + Vector3(0, 0.1, 9))
	var people: Array[Node3D] = []
	var row: PackedStringArray = ["npc_noa", "npc_ayla", "npc_eule", "npc_luca", "npc_mia", "npc_jonas"]
	for index: int in row.size():
		var person := (load("res://assets/models/characters/%s.glb" % row[index]) as PackedScene).instantiate() as Node3D
		_main.add_child(person)
		person.global_position = world.ground_position(middle + Vector3((index - 2.5) * 0.62, 0, -0.35 * (index % 2)))
		person.rotation.y = PI + deg_to_rad((2.5 - index) * 5.0)
		var moves := person.find_child("AnimationPlayer") as AnimationPlayer
		if moves != null:
			for animation: StringName in moves.get_animation_list():
				if String(animation).contains("idle"):
					moves.play(animation)
					moves.seek(index * 0.7, true)
					break
		people.append(person)
	var camera := Camera3D.new()
	camera.fov = 38.0
	_main.add_child(camera)
	camera.global_position = middle + Vector3(0.4, 1.45, 5.2)
	camera.look_at(middle + Vector3.UP * 0.95)
	camera.make_current()
	_player.visible = false
	_hud.visible = false
	await _frames(30)
	await _save("gruppe")
	_player.visible = true
	_hud.visible = true
	camera.queue_free()
	for person: Node3D in people:
		person.queue_free()


# Fuchs am Waldrand, aus der Nähe.
func _fox_photo() -> void:
	var world := _main.get_node("World") as GameWorld
	var fox := (load("res://assets/models/animals/animal_fox.glb") as PackedScene).instantiate() as Node3D
	_main.add_child(fox)
	var place: Vector3 = world.ground_position(Vector3(-66, 0, 56))
	fox.global_position = place
	var moves := fox.find_child("AnimationPlayer") as AnimationPlayer
	for animation: StringName in moves.get_animation_list():
		if String(animation).contains("idle"):
			moves.play(animation)
			break
	await _teleport(place + Vector3(0, 0.1, 7))
	_player.visible = false
	_hud.visible = false
	for turn: int in 8:
		var camera := Camera3D.new()
		camera.fov = 34.0
		_main.add_child(camera)
		var eye: Vector3 = place + Vector3(0, 0, 1.9).rotated(Vector3.UP, turn * PI / 4.0)
		camera.global_position = world.ground_position(eye, 0.62)
		camera.look_at(place + Vector3.UP * 0.32)
		camera.make_current()
		await _save("fuchs_%d" % turn)
		camera.queue_free()
	fox.queue_free()
	_player.visible = true
	_hud.visible = true


func _animal_photo(animals: Array[Animal], picture: String) -> void:
	if animals.is_empty():
		print("Keine Tiere: ", picture)
		return
	var length: float = {"cow": 5.0, "deer": 4.0, "goat": 3.6, "sheep": 3.6, "fox": 2.6, "dog_blaess": 2.6, "marmot": 2.0,
		"eagle": 5.0, "duck": 1.9, "chicken": 1.9}.get(animals[0].data.id.trim_prefix("animal_"), 1.2)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 50.0
	_main.add_child(camera)
	var world := _main.get_node("World") as GameWorld
	for attempt: int in animals.size() * 6:  # freie Sicht suchen
		var animal: Animal = animals[attempt % animals.size()]
		var subject: Vector3 = animal.global_position + Vector3.UP * length * 0.12
		var turn: float = [0.8, -0.8, 1.4, -1.4, 0.3, 2.2][attempt / animals.size()]
		camera.global_position = subject - animal.global_basis.z.rotated(Vector3.UP, turn).normalized() * length + Vector3.UP * length * 0.25
		camera.global_position.y = maxf(camera.global_position.y, world.ground_position(camera.global_position).y + 0.3)
		camera.look_at(subject)
		var query := PhysicsRayQueryParameters3D.create(subject + (camera.global_position - subject) * 0.3, camera.global_position + (camera.global_position - subject) * 0.3, 1)
		if world.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			break
	camera.make_current()
	_player.visible = false
	_hud.visible = false
	await _save(picture)
	_player.visible = true
	_hud.visible = true
	camera.queue_free()


# Bewegungen (Grafik-Auftrag 11): Spielfigur bei der Arbeit, auf der Bank, beim Grüssen; Leute laut Tagesplan.
func _tour_moves(state: PlayerState) -> void:
	for tool_id: String in ["beil", "saege", "pickel"]:
		state.inventory.add(tool_id, 1)
	var wood := _node("GatherPoints/Totholz1") as GatherPoint
	await _beside(wood.global_position, 1.3)
	_player.work_on(wood.source, wood.global_position, func(_quality: float, _tool: String) -> void: pass, wood.is_available)
	await _action_photo("b1_hacken", 0.38)
	_player.perform(FigureMoves.SAW, GameData.get_item("saege"), 3.0)
	await _action_photo("b2_saegen", 0.8)
	_player.perform(FigureMoves.GATHER, null, 3.0)
	await _action_photo("b3_sammeln", 0.8)
	_player.perform(FigureMoves.SALUTE)
	await _action_photo("b4_pfadigruss", 0.9)
	_player.perform(FigureMoves.DANCE)
	await _action_photo("b5_tanzen", 1.4)
	var bench := _node("Interactables/BankDorfplatz") as RestSpot
	await _beside(bench.global_position + bench.global_basis.z * 1.0, 0.2)
	_player.sit_on(bench.seat_for(_player.global_position))
	await _action_photo("b6_bank", 1.2)
	_player.stand_up()
	_clock.set_time(0, 9.0)
	await _photo(Vector3(-11, 1.8, 129.6), Vector3(-14.7, 0.9, 132), "b7_gisler_knetet")
	_clock.set_time(0, 19.0)
	await _photo(Vector3(-0.6, 1.5, 117.6), Vector3(-2.4, 0.8, 121), "b8_feierabend")
	_clock.set_time(0, 20.8)
	await _photo(Vector3(-4.2, 1.7, -16.6), Vector3(-8.6, 0.6, -13.2), "b9_am_feuer")
	_clock.set_time(0, 5.9)
	await _photo(Vector3(-0.6, 1.5, -17.2), Vector3(-2, 0.7, -20.3), "b10_lehnstuhl")
	_clock.set_time(0, 9.0)
	await _portrait("Vreni", "b11_garten")


# Stellt die Spielfigur «distance» Meter südlich hin, Blick nach Norden auf den Ort.
func _beside(place: Vector3, distance: float) -> void:
	var world: GameWorld = _main.get_node("World")
	_player.restore_transform(world.ground_position(place + Vector3(0, 0, distance), 0.05), 0.0)
	await _frames(40)


# Spielfigur von schräg vorn, «seconds» nach Beginn der Bewegung.
func _action_photo(picture: String, seconds: float) -> void:
	var camera: Camera3D = Camera3D.new()
	camera.fov = 50.0
	_main.add_child(camera)
	var facing: Vector3 = _player.get_facing_direction()
	camera.global_position = _player.global_position + facing * 1.2 + facing.cross(Vector3.UP) * 2.9 + Vector3.UP * 1.5
	camera.look_at(_player.global_position + Vector3.UP * 0.85 + facing * 0.3)
	camera.make_current()
	_hud.visible = false
	await get_tree().create_timer(seconds).timeout
	await _save(picture)
	_hud.visible = true
	camera.queue_free()
	await _frames(5)


# Nahaufnahme von vorn, etwas seitlich.
func _portrait(node_name: String, picture: String) -> void:
	var npc := _node("Interactables/" + node_name) as Node3D
	var front: Vector3 = npc.global_basis.z * 2.6 + npc.global_basis.x * 1.1
	var place := Vector3(npc.global_position.x, 0.0, npc.global_position.z)  # _photo rechnet die Höhe ab Boden
	await _photo(place + front + Vector3(0, 1.5, 0), place + Vector3(0, 0.95, 0), picture)


# Requisiten (Grafik-Auftrag 8): lose Dinge im Dorf, am See, auf der Alp und beim Heim.
func _tour_props() -> void:
	await _photo(Vector3(-9.5, 2.4, 100), Vector3(-19, 1.0, 98), "r1_dorfladen")
	await _photo(Vector3(-9.5, 2.5, 131), Vector3(-16, 1.0, 134), "r2_holzofen")
	await _photo(Vector3(52, 3.0, 106), Vector3(60, 1.5, 119), "r3_saegerei")
	await _photo(Vector3(106, 2.6, 128), Vector3(107, 1.4, 113), "r4_spielwiese")
	await _photo(Vector3(153, 3.0, 104), Vector3(161, -1.0, 97), "r5_boote")
	await _photo(Vector3(0, 2.2, -12), Vector3(0, 1.2, -22), "r6_laternen")
	await _photo(Vector3(0.3, 2.0, 7), Vector3(0, 1.4, 3.5), "r7_infotafel")
	await _photo(Vector3(-47.5, 1.7, -340.5), Vector3(-52.0, 0.5, -338.6), "r8_heuballen")


func _tour_waymarks() -> void:
	await _photo(Vector3(-198, 1.7, -62), Vector3(-203, 3.0, -69), "w1_hochsitz")
	await _photo(Vector3(-257, 1.5, 35.4), Vector3(-260, 0.6, 40), "w2_fuchsbau")
	await _photo(Vector3(23.4, 2.0, -11), Vector3(28.5, 1.0, -4), "w3_aussichtskanzel")
	await _photo(Vector3(33, 4, 8), Vector3(27, 1.5, -6), "w4_kanzel_von_unten")
	await _photo(Vector3(39, 2.2, -79), Vector3(48, 0.5, -75), "w5_bachsteg")
	await _photo(Vector3(-0.8, 1.8, 4.4), Vector3(-2.9, 1.9, 1.6), "w6_wegweiser")
	await _photo(Vector3(46, 1.7, 107), Vector3(49, 1.3, 102.6), "w7_wegkreuz")
	await _photo(Vector3(-29.5, 1.5, -178), Vector3(-27.6, 0.5, -181.5), "w8_steinmann")


# Lagerbauten (Grafik-Auftrag 6): Lagerplatz, Werkbank, Materiallager, Abteilungsplatz, Hängebrücke, Unterstand.
func _tour_camp_buildings(state: PlayerState) -> void:
	_tour_stake(state, Vector2(23.5, 47))
	await _photo(Vector3(20, 1.7, 31), Vector3(23.5, 1.4, 45), "l1_lagertor")
	await _photo(Vector3(20, 1.7, 47), Vector3(13, 0.7, 50.5), "l2_kueche")
	await _photo(Vector3(24, 1.7, 46), Vector3(22, 1.0, 56), "l3_zelte")
	await _photo(Vector3(24, 1.6, 50), Vector3(21, 0.6, 56), "l3b_zelt_nah")
	await _photo(Vector3(37, 5, 35), Vector3(23, 0.6, 48), "l4_lagerplatz")
	Server.camps.ground.leave(Server.LOCAL_PLAYER_ID)
	state.camp.cancel()
	await _photo(Vector3(3.6, 1.6, -19), Vector3(6.8, 0.7, -20.5), "l5_werkbank")
	if state.account_id.is_empty():
		state.account_id = "tour"
	Server.raise_stat(Server.LOCAL_PLAYER_ID, "story_chapter", 3)
	Events.guild_requested.emit(GuildPanel.PAGE_FOUND)
	await _frames(5)
	var settings: Dictionary = (_hud.get_open_panel() as GuildPanel).draft.duplicate(true)
	settings["name"] = "Pfadi Bergfalken"
	settings["tie_colors"] = [2, 4]
	Server.departments.request_found(Server.LOCAL_PLAYER_ID, settings)
	Server.departments.request_choose_plot(Server.LOCAL_PLAYER_ID, "platz_dachs")
	_hud.close_panel()
	await _photo(Vector3(-43, 1.7, 48.5), Vector3(-47, 1.1, 46), "l6_materiallager")
	await _photo(Vector3(-47, 1.7, 44), Vector3(-38, 3.6, 33), "l7_abteilungsplatz")
	(_node("RopeBridgeTannbach") as RopeBridge)._set_built(true)
	await _photo(Vector3(39.5, 1.7, 17), Vector3(47, 1.6, 12), "l8_haengebruecke")
	await _photo(Vector3(23, 1.7, -6.5), Vector3(21.5, 1.1, -13), "l9_unterstand")
	var door: InstanceDoor = _node("Interactables/VreniTuer")
	await _teleport(door.global_position + Vector3(-1.6, 0.1, 0))
	Server.request_use_door(Server.LOCAL_PLAYER_ID, door)
	await _save("l10_estrich")


# Bild mit eigener Kamera auf Augenhöhe statt der Spielkamera. y zählt ab dem Boden an dieser Stelle.
func _photo(from: Vector3, target: Vector3, file_name: String) -> void:
	var world: GameWorld = _main.get_node("World")
	await _teleport(world.ground_position(from + Vector3(0, 0, 2), 0.1))
	var camera: Camera3D = Camera3D.new()
	camera.fov = 60.0
	_main.add_child(camera)
	camera.global_position = world.ground_position(from, from.y)
	camera.look_at(world.ground_position(target, target.y))
	camera.make_current()
	_player.visible = false
	_hud.visible = false
	var latest: int = Time.get_ticks_msec() + 30000
	while world.ready_share(world.streamer.load_distance) < 1.0 and Time.get_ticks_msec() < latest:
		await get_tree().process_frame  # sonst fehlen ferne Bäume auf dem Bild
	if _measure_fps:
		await _print_fps(file_name)
	await _save(file_name)
	_player.visible = true
	_hud.visible = true
	camera.queue_free()


# Kompass-Rätsel 3.2: beim ersten Wegzeichen, Peilung 222° eingestellt, keine Zielmarkierung.
func _tour_compass_puzzle(state: PlayerState) -> void:
	state.inventory.add("kompass", 1)
	state.quest_log.load_from_dict({"active": {"main_3_2": {"step": 0, "progress": 0}}})
	var sign_position: Vector3 = _node("Interactables/Wegzeichen1").global_position
	await _view(sign_position + Vector3(2, 0, 2), Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(-200.0)),
		"33b_kompass_peilung")


# Tagespläne der Figuren: Markt am Mittwoch, Mittag am Brunnen, Abend am Feuer, Förster auf dem Hochsitz,
# Karte mit den Figuren. Am Schluss wieder Mittwochmittag (wie der Rest der Tour).
func _tour_schedules() -> void:
	var market: TimedPresence = _main.get_node("World/Markt")
	_clock.set_time(2, 10.0)
	market.update_now()
	await _view(Vector3(-3, 0, 112), Vector3(1, 0, -0.15), "35_markt_mittwoch")
	_clock.set_time(0, 12.5)
	market.update_now()
	await _view(Vector3(-8, 0, 127), Vector3(0, 0, -1), "36_mittag_am_brunnen")
	_clock.set_time(0, 20.5)
	await _view(Vector3(-4, 0, -3), Vector3(-0.25, 0, -1), "37_abend_am_feuer")
	_clock.set_time(0, 19.0)
	await _view(Vector3(-189, 0, -55), Vector3(-1, 0, -1), "38_foerster_hochsitz")
	_clock.set_time(0, 12.5)
	await _view(Vector3(0, 0, 0), Vector3(0, 0, -1), "39_vorher")
	var map_panel: MapPanel = _main.get_node("HUD/Root/SideMenus/MapPanel")
	_hud.open_panel(map_panel)
	while not map_panel.is_ready():
		await _frames(5)
	await _save("39_karte_figuren")
	_hud.close_panel()
	_clock.set_time(2, 12.0)
	market.update_now()


# Alle Entdeckungsorte mit ihren Landmarken, aus 5 m Entfernung (mit Banner «Entdeckt!»).
func _tour_discoveries() -> void:
	for node: Node in get_tree().get_nodes_in_group(DiscoverySpot.GROUP):
		var spot := node as DiscoverySpot
		var look := Vector3(0.6, 0, -1).normalized()
		await _view(spot.global_position - look * 5.0, look, "e_" + spot.discovery.id)


func _node(path: String) -> Node3D:
	return _main.get_node("World/" + path)


func _teleport(position: Vector3) -> void:
	_player.global_position = position
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await _frames(40)


# Figur an einen Ort der Welt stellen (auf den Boden) und in Richtung «look» schauen lassen.
func _view(position: Vector3, look: Vector3, file_name: String) -> void:
	var world: GameWorld = _main.get_node("World")
	_player.restore_transform(world.ground_position(position, 0.1), atan2(-look.x, -look.z))
	await _frames(40)
	if _measure_fps:
		await _print_fps(file_name)
	await _save(file_name)


func _print_fps(label: String) -> void:
	const SAMPLE: int = 90
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0  # sonst misst man nur die Bildratengrenze (E-101)
	var world: GameWorld = _main.get_node("World")
	var latest: int = Time.get_ticks_msec() + 40000
	while world.ready_share(world.streamer.load_distance) < 1.0 and Time.get_ticks_msec() < latest:
		await get_tree().process_frame
	await _frames(100)
	var start: int = Time.get_ticks_usec()
	await _frames(SAMPLE)
	# Die Bildrate stimmt nur, wenn sonst nichts die Grafikkarte braucht. Zeichenaufrufe und Dreiecke stimmen immer.
	print("%s: %.0f FPS · %d Zeichenaufrufe · %.2f Mio. Dreiecke · Spiel %.1f ms · Physik %.1f ms · %d Knoten" % [label,
		SAMPLE * 1_000_000.0 / (Time.get_ticks_usec() - start),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1_000_000.0,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])


# Leistung an den teuersten Orten, eine Zeile pro Ort. Profil wählen: --profil=hoch
func _tour_performance() -> void:
	_measure_fps = true
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--profil="):
			Graphics.settings_path = "user://settings_tour.cfg"
			Graphics.renderer_override_path = "user://graphics_override_tour.cfg"  # die echte Einstellung bleibt unberührt
			Graphics.set_profile(argument.trim_prefix("--profil="))
	print("Profil: ", Graphics.current_profile().id)
	await _view(Vector3(0, 0, 30), Vector3(0, 0, 1), "leistung_dorf")
	await _view(Vector3(4, 0, 70), Vector3(0, 0, -1), "leistung_dorf_vom_bahnhof")
	await _view(Vector3(0, 0, -20), Vector3(0, 0, 1), "leistung_pfadiheim")
	await _view(Vector3(-150, 0, -40), Vector3(-1, 0, 0), "leistung_wald")
	await _view(Vector3(120, 0, 40), Vector3(1, 0, 0), "leistung_birkensee")
	await _view(Vector3(-320, 0, -150), Vector3(-1, 0, 0), "leistung_spiegelsee")
	DirAccess.remove_absolute("user://settings_tour.cfg")
	DirAccess.remove_absolute("user://graphics_override_tour.cfg")


# Fangtest (E-173): das Spielfeld von oben, dann beide Runden beim Start, mitten im Spiel und am Schluss.
func _tour_chase() -> void:
	TestWorld.is_active = true
	(_hud as Hud)._add_test_panel()
	var world := _main.get_node("World") as GameWorld
	for id: String in ["hase", "zoellner"]:
		var setup: TestSetup = TestWorld.get_setup(id)
		TestWorld.run(_player, setup)
		var chase: ChaseRound = ChaseRound.current
		await _frames(90)
		await _save("fangtest_%s_1_start" % id)
		var above := Camera3D.new()
		_main.add_child(above)
		above.global_position = world.ground_position(chase.place_of(setup.round_data.center)) + Vector3.UP * setup.round_data.radius * 2.1
		above.rotation.x = -PI * 0.5
		above.make_current()
		_hud.visible = false
		await _save("fangtest_%s_2_von_oben" % id)
		_hud.visible = true
		above.queue_free()
		_player.get_camera_rig().get_node("SpringArm3D/Camera3D").make_current()
		while chase.phase == ChaseRound.Phase.COUNTDOWN:
			await _frames(1)
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		await _frames(150)
		await _save("fangtest_%s_3_rennen" % id)
		Input.action_release(&"move_forward")
		Input.action_release(&"sprint")
		if chase is SmugglerRound:
			_player.restore_transform(chase.opponent.global_position + chase.opponent.facing() * 9.0 + Vector3.UP * 0.2, _player.get_yaw())
			await _frames(70)
			await _save("fangtest_%s_4_gesehen" % id)
			_player.restore_transform((chase as SmugglerRound)._bush_places[0] + Vector3.UP * 0.1, _player.get_yaw())
			await _frames(30)
			await _save("fangtest_%s_5_versteck" % id)
		chase.finish(true)
		await _frames(150)
		await _save("fangtest_%s_6_ergebnis" % id)
		_hud.close_panel()
	TestWorld.is_active = false


# Streiche (E-174): alle Haustüren in Lindwil, das Fenster, jemand kommt heraus und rennt, und die Scherze an der eigenen Figur.
func _tour_pranks() -> void:
	var camera := Camera3D.new()
	camera.fov = 50.0
	_main.add_child(camera)
	var home: Node3D = null
	_player.restore_transform(Vector3(-20, -1.5, 112), 0.0)
	await _frames(60)
	for house: String in ["HausNordwest", "HausGasse", "HausSued", "HausWest"]:
		for door: PrankDoor in get_tree().get_nodes_in_group(PrankDoor.PRANK_DOORS):
			if door.get_parent().name == house:
				home = door
		var out: Vector3 = -home.global_basis.z
		Server.pranks._doors[String(Client.path_of(home))] = {"prank": "zahnpasta" if house != "HausGasse" else "tannzapfen", "culprit": 99, "left": 0.0, "resident": null, "rest": 999.0}
		Server.pranks.world_changed.emit()
		_player.restore_transform(home.global_position + out * 9.0 + Vector3.UP * 0.2, 0.0)
		camera.global_position = home.global_position + out * 3.2 + Vector3.UP * 1.7 + home.global_basis.x * 0.8
		camera.look_at(home.global_position + Vector3.UP * 1.0)
		camera.make_current()
		_hud.visible = false
		await _frames(40)
		await _save("streiche_tuer_%s" % house)
	Server.pranks.clear()
	_hud.visible = true
	_player.restore_transform((home as PrankDoor).step_place() + Vector3.UP * 0.1, home.global_rotation.y + PI)
	_player.get_camera_rig().get_node("SpringArm3D/Camera3D").make_current()
	await _frames(40)
	await _save("streiche_1_hinweis")
	(home as PrankDoor).interact(_player)
	await _frames(20)
	await _save("streiche_2_fenster")
	_hud.close_panel()
	Server.pranks.request_play(_player.player_id, home as PrankDoor, "klingeln")
	_player.restore_transform(home.global_position - home.global_basis.z * 9.0 + Vector3.UP * 0.2, home.global_rotation.y + PI)
	while Client.get_prank_world()["doors"].is_empty() or Server.pranks._doors.values()[0]["resident"] == null:
		await _frames(1)
	await _frames(25)
	await _save("streiche_3_kommt_heraus")
	var resident: PrankResident = Server.pranks._doors.values()[0]["resident"]
	while resident.phase < PrankResident.Phase.CHASE:
		await _frames(1)
	await _save("streiche_4_gesehen")
	await _frames(35)
	await _save("streiche_5_rennt")
	Server.pranks.clear()
	# Die Scherze an der eigenen Figur, von hinten und von vorne, mit und ohne Rucksack.
	_hud.visible = false
	_player.restore_transform(Vector3(-20, -1.5, 112), 0.0)
	camera.make_current()
	camera.fov = 30.0
	for pack: String in ["", "rucksack_gross"]:
		var look: CharacterLook = _player.get_visual().look.duplicate(true)
		if pack.is_empty():
			look.garments.erase(&"ruecken")
		else:
			look.garments[&"ruecken"] = pack
		_player.get_visual().look = look
		for prank: PrankData in GameData.get_pranks(PrankData.Target.PLAYER):
			Server.pranks._worn[_player.player_id] = {"prank": prank.id, "note": 2, "by": 99, "by_name": "Kiwi", "left": 99.0, "told": true}
			Server.pranks.world_changed.emit()
			var side: float = 1.0 if prank.is_on_back else -1.0
			var facing: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, _player.get_yaw())
			camera.global_position = _player.global_position - facing * side * (2.4 if prank.is_on_back else 1.3) + Vector3(0.5, 1.5 if prank.is_on_back else 1.62, 0.0)
			camera.look_at(_player.global_position + Vector3.UP * (1.2 if prank.is_on_back else 1.52))
			await _frames(30)
			await _save("streiche_figur_%s%s" % [prank.id, "_rucksack" if not pack.is_empty() else ""])
	Server.pranks.clear()


# Ressourcen abbauen: Baum steht, fällt, liegt, Strunk, vier Wachstumsgrössen.
func _tour_harvest() -> void:
	var field: HarvestField = _main.get_node("World/Harvest")
	await _teleport((_main.get_node("World") as GameWorld).ground_position(Vector3(-22, 0, 18), 0.1))
	await _frames(60)
	var tree: HarvestSpot = null
	for spot: HarvestSpot in field.spots_near(_player.global_position, 40.0):
		if spot.data.id == "baum" and (tree == null or spot.place().distance_to(_player.global_position)
				< tree.place().distance_to(_player.global_position)):
			tree = spot
	var beside: Vector3 = (_main.get_node("World") as GameWorld).ground_position(
		tree.place() + Vector3(0, 0, 1.2), 0.1)
	_player.restore_transform(beside, 0.0)
	await _save("abbauen_1_baum")
	field.hit(tree.id, 1, beside)
	await get_tree().create_timer(0.8).timeout
	await _save("abbauen_2_faellt")
	await get_tree().create_timer(1.0).timeout
	_player.restore_transform(beside + Vector3(4.5, 0.2, 1.0), 0.6)  # von der Seite: Stamm und Strunk
	await _frames(30)
	await _save("abbauen_3_liegt")
	field.hit(tree.id, 1, beside)
	await _save("abbauen_4_strunk")
	_player.restore_transform(beside + Vector3(0, 0, 3), 0.0)
	field.advance(tree.data.regrow_seconds)
	for size: int in tree.data.growth.size():
		await get_tree().create_timer(0.6).timeout
		await _save("abbauen_5_groesse_%d" % (size + 1))
		field.advance(tree.data.growth_seconds)


# Musik am Feuer: einfacher Modus, mit Griffen, der Pass mit «Zu wem?» und das vergessene Rondo im Unterstand.
func _tour_music(state: PlayerState) -> void:
	state.quest_log.load_from_dict({"active": {"side_rondo": {"step": 0, "progress": 0}}})
	Client.quests_changed.emit()
	var book := _node("UnterstandFalkenhuegel/Rondo")
	await _teleport(book.global_position + book.global_basis * Vector3(0, 0, -2.0))
	await _save("musik_rondo_unterstand")
	await _teleport(_node("Interactables/Leihgitarre").global_position + Vector3(0, 0.2, 1.4))
	Events.songs_requested.emit()
	await _save("musik_einfach")
	state.progression.stats["songs_learned"] = 5
	state.inventory.add("rondo", 1)
	var panel := _hud.find_child("SongPanel", true, false) as SongPanel
	panel.set_mode(true)
	await _save("musik_griffe_frei")
	panel.start(GameData.get_song("sternenlager"))
	panel.hold_chord(0)
	panel.play.time = 0.2
	await _save("musik_griffe_zupfen")
	panel.start(GameData.get_song("morgentau"))
	panel.play.time = 3.2
	await _save("musik_griffe_schlagen")
	panel._note_device(InputEventJoypadButton.new())
	await _save("musik_griffe_gamepad")
	panel._note_device(InputEventKey.new())
	var text_size: float = Accessibility.text_size
	Accessibility.settings_path = "user://settings_tour.cfg"
	Accessibility.set_text_size(1.3)
	panel.start(GameData.get_song("sternenlager"))
	await _save("musik_griffe_grosse_schrift")
	Accessibility.set_text_size(text_size)
	GameData.get_song("sternenlager").needs_printed_book = true  # so sehen Lieder aus, die das gedruckte Buch brauchen
	panel.refresh()
	await _save("musik_lied_gesperrt")
	GameData.get_song("sternenlager").needs_printed_book = false
	_hud.close_panel()
	(_hud.get_node("%ProfilePanel") as ProfilePanel).show_stage("wolf")
	_hud.open_panel(_hud.get_node("%ProfilePanel"))
	await _save("pass_wolfstufe")


func _shot_at(path: String, offset: Vector3, file_name: String) -> void:
	await _teleport(_node(path).global_position + offset)
	await _save(file_name)


func _save(file_name: String) -> void:
	await _frames(10)
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(_out_dir.path_join(file_name + ".png"))


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


# Knotentafel mitten im Knüpfen, mit Tipp. Alle Knoten Schritt für Schritt: tests/art/knot_sheet.gd.
func _tour_knots() -> void:
	await _teleport(_node("Interactables/KnotTableHeim").global_position + Vector3(0, 0.1, 1.6))
	Events.knots_requested.emit()
	var knot_panel: KnotPanel = _main.get_node("HUD/Root/Menus/KnotPanel")
	var board: KnotBoard = knot_panel.get_board()
	for id: String in ["mastwurf", "samariterknoten"]:
		knot_panel.select_knot(id)
		var knot: KnotData = GameData.get_knot(id)
		for step: int in knot.order.size() - 2:
			board.choose_point(knot.order[step])
		board.skip_animation()
		board.show_hint = true
		await _save("32_knotentafel_" + id)
	_hud.close_panel()


# Ein laufendes Lager an einer beliebigen Stelle.
func _tour_stake(state: PlayerState, place: Vector2) -> void:
	if state.account_id.is_empty():
		state.account_id = "tour"
	var template: CampTemplate = GameData.get_camp_template("wochenendlager_falkennest")
	state.camp.start_planning(template)
	state.camp.set_program(template.suggested_program)
	state.camp.set_phase(CampState.RUNNING)
	var middle: Vector3 = (_main.get_node("World") as GameWorld).ground_position(Vector3(place.x, 0, place.y))
	state.camp.set_place({"id": "tour_lager", "x": middle.x, "y": middle.y, "z": middle.z, "turn": 0.0})
	Server.camps.resume(Server.LOCAL_PLAYER_ID)


# Freies Bauen (E-096): Lagerplatz als Vorschau, wo es nicht geht, ein Lager und eine Bank irgendwo im offenen Land.
func _tour_free_building(state: PlayerState) -> void:
	var world: GameWorld = _main.get_node("World")
	_tour_stake(state, Vector2(23.5, 47))
	Server.camps.ground.leave(Server.LOCAL_PLAYER_ID)
	state.camp.place = {}
	for item_id: String in ["holz", "bretter", "stein", "blache", "zeltpflock"]:
		state.inventory.add(item_id, 20)
	_hud.open_panel(_main.get_node("HUD/Root/Menus/BuildMenuPanel") as Control)
	await _save("f0_baumenue")
	_hud.close_panel()
	var plan: BuildingData = GameData.get_building("lagerplatz")
	var spot := Vector3.INF
	for index: int in 400:
		var x: float = 700 + (index % 20) * 40
		var z: float = -900 + floorf(index / 20.0) * 90
		var here: Vector3 = world.ground_position(Vector3(x, 0, z))
		var tilt: float = absf(world.streamer.height_at(x - 10.0, z) - world.streamer.height_at(x + 10.0, z))
		if tilt > 3.4 and world.streamer.sampler.is_tree_free(x, z) and BuildRules.check_ground(_player, plan, Transform3D(Basis(), here)).is_empty():
			_player.restore_transform(here + Vector3(0, 0.2, -13), PI)
			await _frames(30)
			if BuildRules.check_placement(_player, plan, Transform3D(Basis(), here), state.account_id).is_empty():
				spot = here
				break
	print("Lager im offenen Land: ", spot)
	var placer := _player.get_node("BuildPlacer") as BuildPlacer
	placer.start(plan)
	await _frames(40)
	await _save("f1_vorschau")
	placer.cancel()
	print("Setzen: ", Server.request_build(Server.LOCAL_PLAYER_ID, "lagerplatz", Transform3D(Basis(), spot)).message)
	await _frames(40)
	var flat := Vector3(spot.x, 0, spot.z)  # _photo misst Höhen ab dem Boden
	await _photo(flat + Vector3(14, 6, -14), flat, "f2_lager_offen")
	await _photo(flat + Vector3(1, 1.8, -7), flat + Vector3(0, 1, 4), "f3_lager_innen")
	var site: Node3D = get_tree().get_first_node_in_group(CampSite.GROUP)
	var post: Vector3 = (site.get_node("Posten") as Node3D).global_position
	post.y = 0.0
	await _photo(post + Vector3(3, 2, -4), post + Vector3(0, 0.6, 0), "f4_posten")
	_player.restore_transform(world.ground_position(Vector3(0, 0, 14)) + Vector3(0, 0.2, 0), 0.0)
	placer.start(GameData.get_building("sitzbank"))
	await _frames(40)
	await _save("f5_auf_dem_weg")
	placer.cancel()


# Heime ohne Dorf (E-097): eines im Tannental, ein Pfadiheim allein im offenen Land.
func _tour_free_homes(state: PlayerState) -> void:
	var world: GameWorld = _main.get_node("World")
	var sampler: TerrainSampler = world.streamer.sampler
	state.account_id = "tour"
	for part: Array in [["grundstueck_eigenheim", "eigenheim", Vector2(-300, -300), 23.0, "player:tour", "q1_tannental"],
			["grundstueck_pfadiheim", "pfadiheim", Vector2(700, -900), 40.0, "player:nachbar", "q2_offen"]]:
		var data := GameData.get_building(part[0]) as HomePlotData
		for index: int in 900:
			var spot: Vector2 = part[2] + Vector2(index % 30, floorf(index / 30.0)) * part[3]
			var placement: Transform3D = HomeRules.snap_site(data, Vector3(spot.x, 0, spot.y), index % 4)
			var site := HomeRules.Site.new()
			HomeRules.check_land(sampler, data, placement, site, [])
			if not site.problem.is_empty() or not sampler.is_tree_free(spot.x, spot.y) or site.path.is_empty() == (index % 2 == 0 and part[1] == "eigenheim"):
				continue
			await _teleport(world.ground_position(Vector3(spot.x, 0.0, spot.y), 0.3))
			await _frames(60)
			site = HomeRules.check_site(get_tree(), data, placement)
			if not site.problem.is_empty():
				continue
			if part[1] == "eigenheim":
				var placer := _player.get_node("HomePlacer") as HomePlacer
				placer.start_stake(data)
				await _frames(40)
				await _save("q0_abstecken")
				placer.stop()
			placement.origin.y = site.height
			var plot: HomePlot = Server._spawn_building(get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP), data, placement, Uuid.v4(), part[4])
			plot.set_project({"stage": 4, "name": "Bei Biber", "village": "", "rooms": {}, "store": {},
				"path": Array(site.path).map(func(point: Vector2) -> Array: return [point.x, point.y])})
			for entry: Array in GameData.homes.blueprints[part[1]].pieces:
				Server.homes._place(plot, GameData.homes.get_element(entry[0]), HomeService.blueprint_place(plot, entry))
			while world.streamer.is_refreshing():
				await _frames(5)
			await _frames(90)
			var turned := Basis(Vector3.UP, plot.global_rotation.y)
			var far: float = data.side()
			await _camera_shot(plot.from_grid(turned * Vector3(far * 0.7, far * 0.35, -far * 1.1)), plot.from_grid(Vector3(0, 1.5, 0)), part[5] + "_vorn")
			await _camera_shot(plot.from_grid(turned * Vector3(-far * 0.9, far * 0.7, far * 0.9)), plot.from_grid(Vector3.ZERO), part[5] + "_hinten")
			break
