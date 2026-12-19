# Beschreibt eine Figur, mit der man sprechen kann. Dateien in data/npcs/.
# Die Figur in der Welt (scenes/npc/npc.tscn) verweist auf eine dieser Dateien.
class_name NpcData
extends Resource

## Eindeutiger Schlüssel, z. B. «npc_rueegg». Quests verweisen darauf.
@export var id: String = ""
@export var display_name: String = ""
## Was die Figur sagt, wenn sie nichts Besonderes zu sagen hat.
@export_multiline var greeting: String = ""
## Farbe der Kleidung: Name eines Farbfeldes der Palette (documentation/architecture/farbpalette.md).
@export var body_swatch: StringName = &"stoff_grau"
