# Alles, was über einer Figur steht: Name, Tätigkeit, «!» für eine neue Aufgabe und was sie gerade sagt.
#
# Dieser Node merkt sich nur die Texte und den Ort (knapp über dem Kopf, dort beginnt die unterste Zeile). Gezeichnet werden sie
# von FigureTextLayer. Er hängt in den Szenen der Figuren: npc.tscn, player.tscn, remote_player.tscn; Pferde legen ihn selbst an.
class_name FigureText
extends Node3D

const GROUP: StringName = &"figure_texts"
## Hier hängt der Node in den Szenen der Figuren.
const PATHS: Array[NodePath] = [^"FigureText", ^"Visual/FigureText"]

## Name der Figur (leer = keiner, z. B. bei der eigenen Figur).
@export var title: String = ""
## Was sie gerade tut, steht aus der Nähe klein unter dem Namen.
var activity: String = ""
## Hat sie eine neue Aufgabe («!»)?
var has_offer: bool = false
## Was sie gerade sagt.
var speech: String = ""

# Stand der Anzeige, führt nur FigureTextLayer: wie deutlich der Text und die Tätigkeit gerade sind (0 bis 1), wie hoch er auf dem
# Bildschirm steht, wie weit die Figur weg ist und wie oft hintereinander sie verdeckt war.
var opacity: float = 0.0
var activity_opacity: float = 0.0
var height: float = 0.0
var distance: float = INF
var times_hidden: int = FigureTextLayer.HIDDEN_AFTER

var _speech_number: int = 0


func _ready() -> void:
	add_to_group(GROUP)


## Der Text über dieser Figur (null = sie hat keinen).
static func of(figure: Node) -> FigureText:
	for path: NodePath in PATHS:
		var found := figure.get_node_or_null(path) as FigureText
		if found != null:
			return found
	return null


## Zeigt einige Sekunden lang, was die Figur sagt.
func say(words: String, seconds: float) -> void:
	speech = words
	_speech_number += 1
	var number: int = _speech_number
	await get_tree().create_timer(seconds).timeout
	if number == _speech_number:  # sonst hat sie inzwischen etwas Neues gesagt
		speech = ""


func is_empty() -> bool:
	return title.is_empty() and activity.is_empty() and speech.is_empty() and not has_offer


## Ort in der Welt, an dem die unterste Zeile beginnt (so weich bewegt wie die Figur selbst).
func place() -> Vector3:
	return get_global_transform_interpolated().origin
