# Eine Fähigkeit (Konzept 8.2), z. B. Naturkenntnisse. Dateien: data/skills/*.tres.
# Was eine Stufe freischaltet, steht beim Inhalt selbst (required_skill und required_level bei Rezept, Bauplan,
# Sammelstelle und Quest); GameData.unlocks_at() sammelt es für die Anzeige.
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
