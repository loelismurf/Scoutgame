# Infotafel (und andere Dinge zum Anschauen): zeigt beim Benutzen einen Titel und einen Text im HUD.
#
# Ablauf: Kind-Node «Interactable» meldet die Benutzung → diese Datei sendet
# Events.message_requested → das HUD (scripts/ui/hud.gd) zeigt den Text an.
# Titel und Text werden pro Tafel im Inspektor gesetzt (Szene der Testwelt).
extends StaticBody3D

## Breite der Titelleiste am Modell (Meter); längere Titel werden kleiner geschrieben.
const TITLE_WIDTH: float = 1.36

## Überschrift; steht auch auf der Tafel selbst.
@export var title: String = ""
## Text, der beim Lesen erscheint.
@export_multiline var message: String = ""
## Optional: Kennung für Quest-Ziele «interact» (z. B. «aussichtstafel»).
@export var quest_interaction_id: String = ""

# Schrift auf der Tafel – fehlt bei Dingen, die man nur anschaut (z. B. Nähtisch).
@onready var _title_label: WorldLabel = get_node_or_null(^"TitleLabel")
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	if _title_label != null:
		_title_label.text = title
		_fit_title()
	_interactable.interaction_id = quest_interaction_id


func _on_interactable_interacted(_user: Node3D) -> void:
	Events.message_requested.emit(title, message)


func _fit_title() -> void:
	var font: Font = _title_label.font if _title_label.font != null else ThemeDB.fallback_font
	var text_width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, _title_label.font_size).x
	if text_width * _title_label.pixel_size > TITLE_WIDTH:
		_title_label.pixel_size = TITLE_WIDTH / text_width
		_title_label.update_reach()
