# Eine Zeile der Farbpalette: eine Farbgruppe (z. B. Holz) mit bis zu 16 benannten Farbfeldern.
# Siehe ArtPalette und documentation/architecture/produktionsstandards.md, Abschnitt 4.
#
# Zwei Listen statt eines Dictionarys, weil Godot Dictionary-Schlüssel beim Speichern alphabetisch sortiert –
# die Spalte eines Feldes muss aber fest bleiben (Blender-Modelle zeigen mit ihren UVs genau dorthin).
@tool
class_name PaletteRow
extends Resource

## Name der Gruppe, nur für Menschen (erscheint in der Feldtabelle der Dokumentation).
@export var group: String = ""
## Feldnamen, eindeutig im ganzen Spiel, klein mit Unterstrich (z. B. holz_mittel).
## Position in der Liste = Spalte im Palettenbild. Neue Felder nur hinten anhängen.
@export var names: Array[StringName] = []
## Farbe zu jedem Feldnamen (gleiche Position wie in names).
@export var colors: Array[Color] = []
