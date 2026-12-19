# Hauptszene: Welt, eigene Figur, HUD und die Spiel-Systeme (scenes/main/main.tscn).
# Ein reiner Server («-- --server») braucht keine eigene Figur und kein HUD – die werden hier abgeschaltet.
extends Node3D

@onready var _player: Player = $Player
@onready var _hud: CanvasLayer = $HUD


func _ready() -> void:
	Network.ensure_started()
	if Network.has_local_player():
		return
	Server.unregister_player(_player.player_id)
	_player.hide()
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_hud.hide()
	_hud.process_mode = Node.PROCESS_MODE_DISABLED
