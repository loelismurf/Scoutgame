# Macht ein Objekt «benutzbar»: Infotafel, Laterne, später Werkbank, Truhe, NPC …
#
# So wird es verwendet:
# 1. Einen Area3D-Node mit diesem Skript als Kind an das Objekt hängen.
# 2. Eine CollisionShape3D darunter legen (bestimmt, wie nah man herankommen muss).
# 3. Das Signal «interacted» mit einem Skript am Objekt verbinden – dort passiert die eigentliche Aktion.
#
# Der Interactor an der Spielerfigur findet diese Areas über die Physik-Ebene 3 «interactable».
# Wichtig für Block B: Ändert eine Aktion den Spielstand (Inventar, Quests …), schickt das Objekt
# eine Anfrage an die Spiellogik statt den Zustand selbst zu ändern.
class_name Interactable
extends Area3D

## Wird ausgelöst, wenn jemand das Objekt benutzt. «user» ist die Figur, die es benutzt hat.
signal interacted(user: Node3D)

## Physik-Ebene 3 «interactable» als Bitwert (Ebene 1 = 1, Ebene 2 = 2, Ebene 3 = 4).
const INTERACTABLE_LAYER: int = 4
## Alle benutzbaren Objekte sind in dieser Gruppe (z. B. für Quest-Markierungen).
const GROUP: StringName = &"interactables"

## Text im Hinweis, z. B. «Tafel lesen». Die Taste wird automatisch davor gesetzt.
@export var prompt_text: String = "Benutzen"
## Ausgeschaltete Objekte werden nicht angezeigt und lassen sich nicht benutzen.
@export var enabled: bool = true
## Optional: Kennung für Quest-Ziele «interact» (z. B. «feuerschale_falkennest»). Ist sie gesetzt,
## meldet das Objekt jede Benutzung dem Server, damit passende Quest-Ziele erfüllt werden.
@export var interaction_id: String = ""
## true = das Objekt ist nur für Aufgaben da (Arbeitsstelle wie Äste oder Teigtisch). Bringt das
## Benutzen keine Aufgabe weiter, erklärt der Server, warum (falsche Reihenfolge, Werkzeug fehlt …).
@export var quest_only: bool = false
## Taste gedrückt halten wiederholt das Benutzen so oft (Bäume fällen, Steine abklopfen). 0 = nur einmal.
@export_range(0.0, 5.0, 0.05, "suffix:s") var repeat_seconds: float = 0.0
## Bewegung der Figur beim Benutzen (FigureMoves). Leer = keine; Arbeiten mit Schlägen bestimmen sie selbst.
@export var user_move: StringName = &"use"


func _ready() -> void:
	# Feste Einstellungen, damit kein Objekt aus Versehen auf der falschen Ebene liegt.
	collision_layer = INTERACTABLE_LAYER
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group(GROUP)


func interact(user: Node3D) -> void:
	if not enabled:
		return
	interacted.emit(user)
	if user is Player and not interaction_id.is_empty():
		Client.interact(self)
