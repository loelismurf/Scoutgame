# Anzeige-Effekte in der Welt, ausgelöst durch Meldungen des Servers.
# Bisher: Ein neues Gebäude «poppt» auf (wächst mit leichtem Überschwingen auf volle Grösse).
# Reine Anzeige – ändert nichts am Spielstand.
class_name WorldEffects
extends Node

## Dauer des Aufpopp-Effekts.
@export_range(0.1, 2.0, 0.05, "suffix:s") var pop_duration: float = 0.45
## Startgrösse beim Aufpoppen (1 = volle Grösse).
@export_range(0.05, 1.0, 0.05) var pop_start_scale: float = 0.3


func _ready() -> void:
	Server.building_spawned.connect(_on_building_spawned)


func _on_building_spawned(instance: Node3D, _building: BuildingData) -> void:
	if instance is HomePlot or instance is CampSite:
		return
	if instance is HomePiece:  # nur das Sichtbare wächst, die Kollision ist sofort richtig
		instance = instance.get_node(^"Mesh") as Node3D
	var final_scale: Vector3 = instance.scale
	instance.scale = final_scale * pop_start_scale
	instance.create_tween().tween_property(instance, "scale", final_scale, pop_duration) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
