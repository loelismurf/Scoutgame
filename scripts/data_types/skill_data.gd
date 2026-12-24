# Eine Fähigkeit (Konzept 8.2), z. B. Naturkenntnisse. Dateien: data/skills/*.tres.
# Fähigkeiten schalten Inhalte frei – sie machen niemanden stärker als andere (Fairness-Regel).
class_name SkillData
extends Resource

## Eindeutiger Schlüssel, z. B. «natur». Nie ändern (steht in Spielständen und Quests).
@export var id: String = ""
@export var display_name: String = ""
@export var icon: Texture2D
@export_multiline var description: String = ""
## Reihenfolge in der Anzeige.
@export var order: int = 0
## Freischaltungen: Stufe → Text (gleich lange Listen).
@export var unlock_levels: Array[int] = []
@export var unlock_texts: Array[String] = []


## Text der Freischaltung auf genau dieser Stufe (leer = keine).
func unlock_at(level: int) -> String:
	var index: int = unlock_levels.find(level)
	return unlock_texts[index] if index >= 0 and index < unlock_texts.size() else ""
