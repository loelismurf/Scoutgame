# Automatischer Rauchtest («Smoke Test») für den Prototyp – läuft ohne Fenster.
#
# Start (PowerShell, im Projektordner):
#   & "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . res://tests/smoke_test.tscn
#
# Lädt die echte Hauptszene, simuliert Tastendrücke und prüft:
#   Figur steht auf dem Boden · springt · läuft vorwärts · Kamera ist aktiv · Infotafel wird erkannt und
#   zeigt ihren Text · Laterne schaltet um · Sturz über den Rand setzt die Figur zurück.
# Ergebnis: Exit-Code 0 = alles in Ordnung, 1 = mindestens ein Fehler (Details in der Ausgabe).
extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")

var _failures: int = 0
var _last_message_title: String = ""


func _ready() -> void:
	SaveSession.enabled = false  # der Rauchtest soll keinen echten Spielstand anlegen
	_run_all.call_deferred()


func _run_all() -> void:
	var main: Node = MAIN_SCENE.instantiate()
	add_child(main)
	Events.message_requested.connect(_on_message_requested)

	var player := main.get_node("Player") as Player
	var interactor := player.get_node("Interactor") as Interactor
	var hud := main.get_node("HUD") as Hud
	var welcome_sign: Node3D = main.get_node("TestArea/Interactables/WelcomeSign")
	var lantern: Node3D = main.get_node("TestArea/Interactables/LanternLeft")

	await _wait_physics_frames(60)
	_check(player.is_on_floor(), "Figur steht nach dem Start auf dem Boden")
	_check(get_viewport().get_camera_3d() != null, "Eine Kamera ist aktiv")

	# Springen: kurz drücken, nach ein paar Bildern muss die Figur deutlich höher sein.
	var ground_y: float = player.global_position.y
	Input.action_press("jump")
	await _wait_physics_frames(2)
	Input.action_release("jump")
	await _wait_physics_frames(12)
	_check(player.global_position.y > ground_y + 0.5, "Figur springt")
	await _wait_physics_frames(60)
	_check(player.is_on_floor(), "Figur landet wieder")

	# Vorwärts laufen: Die Kamera schaut beim Start nach -Z, also muss z kleiner werden.
	var start_z: float = player.global_position.z
	Input.action_press("move_forward")
	await _wait_physics_frames(45)
	Input.action_release("move_forward")
	await _wait_physics_frames(20)
	_check(start_z - player.global_position.z > 1.5, "Figur läuft vorwärts (in Blickrichtung der Kamera)")

	# Die Willkommenstafel steht direkt vor dem Startpunkt und muss jetzt in Reichweite sein.
	var sign_interactable: Interactable = welcome_sign.get_node("Interactable")
	_check(interactor.current_target == sign_interactable, "Willkommenstafel wird als Ziel erkannt")
	await _press_action("interact")
	_check(_last_message_title == "Willkommen im Tannental", "Tafel schickt ihren Text ans HUD")
	_check(hud.is_message_visible(), "HUD zeigt die Meldung an")

	# Laterne: vor die Laterne stellen, benutzen, Zustand muss wechseln.
	var light: OmniLight3D = lantern.get_node("Light")
	var was_lit: bool = light.visible
	_teleport(player, lantern.global_position + Vector3(0.0, 0.1, 1.5))
	await _wait_physics_frames(5)
	_check(interactor.current_target == lantern.get_node("Interactable"), "Laterne wird als Ziel erkannt")
	await _press_action("interact")
	_check(light.visible != was_lit, "Laterne schaltet beim Benutzen um")

	# Sturz über den Weltrand: Figur muss zum Startpunkt zurück.
	_teleport(player, Vector3(0.0, -50.0, 0.0))
	await _wait_physics_frames(3)
	_check(player.global_position.y > -1.0, "Sturz unter die Welt setzt die Figur zurück")

	print("")
	if _failures == 0:
		print("ALLE TESTS BESTANDEN")
	else:
		print("%d TEST(S) FEHLGESCHLAGEN" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("  OK      ", description)
	else:
		print("  FEHLER  ", description)
		_failures += 1


func _wait_physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


# Schickt einen echten Tastendruck durch Godots Eingabesystem (wie ein Spieler).
func _press_action(action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	await get_tree().process_frame
	await get_tree().process_frame
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	await get_tree().process_frame


func _teleport(player: Player, target_position: Vector3) -> void:
	player.global_position = target_position
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


func _on_message_requested(title: String, _text: String) -> void:
	_last_message_title = title
