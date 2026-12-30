# Hauptszene: Welt, eigene Figur, HUD und die Spiel-Systeme (scenes/main/main.tscn).
# Ein reiner Server («-- --server») braucht keine eigene Figur und nichts, was auf einen Bildschirm gehört: Die Figur wird hier
# abgeschaltet, der Rest (SCREEN_ONLY) kommt gar nicht erst in die Welt.
extends Node3D

## Gruppe der Hauptszene: Client und Server benennen Welt-Objekte über ihren Pfad ab hier.
const GROUP: StringName = &"main_scene"
## Nur zum Anschauen und Bedienen, ohne Einfluss auf die Regeln. Der reine Server wirft sie weg, bevor sie zu arbeiten beginnen.
const SCREEN_ONLY: Array[NodePath] = [^"HUD", ^"QuestMarkers", ^"WorldEffects", ^"PlaytestSession", ^"HorseWorld", ^"BoatWorld",
	^"StoryScenes", ^"PhotoMode", ^"TouchControls", ^"World/Sky", ^"World/Panorama", ^"World/Clouds", ^"World/Effects"]

@onready var _player: Player = $Player
@onready var _hud: Hud = get_node_or_null(^"HUD")


func _enter_tree() -> void:
	add_to_group(GROUP)
	if not Network.has_local_player():
		for path: NodePath in SCREEN_ONLY:
			get_node(path).free()


func _ready() -> void:
	Network.ensure_started()
	# Der Spielserver startet die Docker-Dienste (eCamp + Brücke) selbst – je nach Spielart (E-036).
	if Network.is_server():
		Server.ecamp.autostart(Network.mode, OS.get_cmdline_user_args())
	if TestWorld.is_active:
		TestWorld.prepare(_player.player_id)
	if Network.has_local_player():
		return
	add_child(ServerWatch.new(SaveSession.choose_root()))
	Server.unregister_player(_player.player_id)
	_player.hide()
	_player.process_mode = Node.PROCESS_MODE_DISABLED


## Vom Ladebild aufgerufen, sobald die Welt steht: beim ersten Mal die Einleitung und die Anleitung, sonst gleich losspielen.
## In der Testwelt geht es direkt ins Testfenster.
func start_playing() -> void:
	if TestWorld.is_active:
		Events.cutscene_toggled.emit(false)
		_hud.open_tests()
	elif ArrivalIntro.should_play(_player):
		var intro := ArrivalIntro.new()
		intro.player = _player
		intro.finished.connect(_hud.open_guide)
		intro.finished.connect(_hud.start_key_hints)
		add_child(intro)
	else:
		Events.cutscene_toggled.emit(false)
		_hud.start_key_hints()
