# Eine Bauzone: Nur innerhalb solcher Bereiche darf gebaut werden (Konzept 4.3 «Bauen»).
# Die Grösse wird im Inspektor festgelegt; die Zone ist ein Quader um ihren Mittelpunkt.
class_name BuildZone
extends Node3D

## Was für eine Zone das ist: öffentlich, Platz einer Abteilung (GuildPlot) oder Lagerfeld (CampField).
enum Kind { PUBLIC, GUILD, CAMP }

## Gruppe, über die die Bauregeln alle Zonen finden.
const GROUP: StringName = &"build_zones"

## Breite (x), Höhe (y) und Tiefe (z) der Zone.
@export var size: Vector3 = Vector3(10, 6, 10)
@export var kind: Kind = Kind.PUBLIC
## Lagerplatz einer Abteilung (GuildPlot): Hier bauen nur Mitglieder der Abteilung, der dieser Platz
## gehört, und das Gebäude gehört dann der Abteilung. Leer = öffentliche Bauzone.
@export var plot_id: String = ""


func _ready() -> void:
	add_to_group(GROUP)


func contains_point(point: Vector3) -> bool:
	var local: Vector3 = to_local(point)
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.z * 0.5 \
		and local.y >= -0.5 and local.y <= size.y
