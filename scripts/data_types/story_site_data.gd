# Eine Ortsart für neue Orte der endlosen Geschichte (Ruine, Biwak, Quelle …).
# Dateien: data/story/endless/sites/*.tres. Das Aussehen steht in einer Szene (scenes/story/sites/),
# die im Editor frei gestaltet werden kann. Sie braucht zwei Kinder:
#   «Task»          – eine Arbeitsstelle (TaskSpot, z. B. scenes/interactables/task_crate.tscn)
#   «WandererSpot»  – Marker3D, dort steht die wandernde Figur (falls die Episode eine braucht)
class_name StorySiteData
extends Resource

## Eindeutiger Schlüssel, z. B. «ruine».
@export var id: String = ""
## Name des Ortes; einer wird gewählt, {flur} ist ein Flurname aus weaver.tres.
## Weiblich oder sächlich mit Artikel: «die alte Mauer am {flur}».
@export var label_patterns: Array[String] = []
## Aussehen (mit den Kindern «Task» und «WandererSpot»).
@export var scene: PackedScene
## Hinweis an der Arbeitsstelle, z. B. «Untersuchen».
@export var prompt_text: String = "Untersuchen"
