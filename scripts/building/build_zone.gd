# Der Platz einer Abteilung auf der Abteilungswiese (GuildPlot): Was hier gebaut wird, gehört der Abteilung.
# Feste Bauzonen für alle gibt es nicht mehr – gebaut wird überall, wo Platz ist (BuildRules, Entscheid E-096).
# Die Zone ist ein Quader um ihren Mittelpunkt.
class_name BuildZone
extends Node3D

## Gruppe, über die die Bauregeln alle Plätze finden.
const GROUP: StringName = &"build_zones"

## Breite (x), Höhe (y) und Tiefe (z) des Platzes.
@export var size: Vector3 = Vector3(10, 6, 10)
## Zu welchem Lagerplatz einer Abteilung (GuildPlot) er gehört.
@export var plot_id: String = ""


func _ready() -> void:
	add_to_group(GROUP)


func contains_point(point: Vector3) -> bool:
	var local: Vector3 = to_local(point)
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.z * 0.5 \
		and local.y >= -0.5 and local.y <= size.y
