# Hauptszene: Welt, eigene Figur, HUD und die Spiel-Systeme (scenes/main/main.tscn).
# Ein reiner Server («-- --server») braucht keine eigene Figur und kein HUD – die werden hier abgeschaltet.
extends Node3D

## Gruppe der Hauptszene: Client und Server benennen Welt-Objekte über ihren Pfad ab hier.
const GROUP: StringName = &"main_scene"

@onready var _player: Player = $Player
@onready var _hud: CanvasLayer = $HUD


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Network.ensure_started()
	# Der Spielserver startet die Docker-Dienste (eCamp + Brücke) selbst – je nach Spielart (E-036).
	if Network.is_server():
		Server.ecamp.autostart(Network.mode, OS.get_cmdline_user_args())
	if Network.has_local_player():
		return
	Server.unregister_player(_player.player_id)
	_player.hide()
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_hud.hide()
	_hud.process_mode = Node.PROCESS_MODE_DISABLED
