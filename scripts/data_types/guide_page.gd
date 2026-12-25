# Eine Karte der Anleitung: Bild, Titel und ein paar kurze Sätze.
class_name GuidePage
extends Resource

@export var title: String = ""
## Tasten stehen als {key:toggle_journal} im Text und stimmen darum auch nach dem Umbelegen.
@export_multiline var text: String = ""
@export var icon: Texture2D
