# Einstellungen des Geschichtenwebers (endlose Geschichte und Entdeckungsorte, E-039).
# Datei: data/story/endless/weaver.tres. Die Bausteine (Themen, Handlungen, Orte) liegen daneben in
# themes/, plots/ und sites/. Beschreibung: documentation/gameplay/endlose-geschichte.md
class_name StoryWeaverConfig
extends Resource

@export_group("Freischalten")
## Ab dieser erledigten Hauptaufgabe liegen Entdeckungsorte in der Welt (Ende Kapitel 1).
@export var discoveries_unlock_quest: String = "main_1_5"
## So viele unentdeckte Orte liegen gleichzeitig in der Welt. Ist einer erledigt, entsteht ein neuer.
@export_range(0, 8) var discovery_count: int = 3
## Die endlose Geschichte beginnt nach der letzten Aufgabe des letzten Kapitels (data/story/kapitel_*.tres).
## So viele Episoden hat eine Geschichte (Auftakt, Mitte …, Finale).
@export_range(2, 6) var episodes_per_story: int = 3

@export_group("Figuren")
## Wer eine Geschichte ins Rollen bringt (NpcData.id von Figuren, die fest in der Welt stehen).
@export var givers: Array[String] = []
## Namen der Wandernden, die man an Orten trifft (mit Beruf, ohne echte Personen).
@export var wanderer_names: Array[String] = []
## Was Wandernde sagen, wenn gerade nichts zu tun ist.
@export var wanderer_greetings: Array[String] = []
## Aussehen der Wandernden, in der gleichen Reihenfolge wie die Namen (assets/models/characters/).
@export var wanderer_models: Array[PackedScene] = []

@export_group("Ortsnamen und Richtung")
## Flurnamen für neue Orte. Männlich oder sächlich, weil sie nach «am»/«beim» stehen («am Krähenfels»).
@export var place_names: Array[String] = []
## Von hier aus wird die Richtung beschrieben: «etwa 300 m nordwestlich <reference_phrase>».
@export var reference_phrase: String = "vom Pfadiheim"
## Lage des Bezugspunkts (x, z).
@export var reference_point: Vector2 = Vector2(0, -20)

@export_group("Platzierung")
## Die Welt, in der die Orte liegen (Gelände, Wege, Seen, Wald).
@export var world: WorldData
## Orte liegen mindestens so weit vom Bezugspunkt weg …
@export_range(0.0, 500.0, 5.0, "suffix:m") var min_distance: float = 90.0
## … und höchstens so weit. Klein genug, dass alle Orte auf der Karte liegen (data/map/: ±400 m).
@export_range(50.0, 800.0, 5.0, "suffix:m") var max_distance: float = 370.0
## Abstand zum Rand der Welt.
@export_range(0.0, 200.0, 5.0, "suffix:m") var world_margin: float = 40.0
## Höchste Steigung am Ort und rundherum.
@export_range(0.0, 45.0, 1.0, "suffix:°") var max_slope: float = 16.0
## Abstand zu Häusern und Plätzen (ebenen Flächen der Welt).
@export_range(0.0, 100.0, 1.0, "suffix:m") var pad_margin: float = 14.0
## Abstand zu Bächen; Wege dürfen nah sein (dort findet man Orte leichter), aber nicht darauf liegen.
@export_range(0.0, 50.0, 1.0, "suffix:m") var water_margin: float = 8.0
## In diesem Umkreis wachsen keine Bäume (Ort muss frei sein).
@export_range(0.0, 30.0, 0.5, "suffix:m") var clear_radius: float = 7.0
## So oft versucht der Weber, einen passenden Platz zu finden.
@export_range(10, 500) var max_tries: int = 120

@export_group("Entdecken")
## In diesem Umkreis um einen unentdeckten Ort gilt er als gefunden.
@export_range(2.0, 40.0, 0.5, "suffix:m") var discovery_radius: float = 14.0
## Umkreis des Ziels «Ort erreichen» in einer Episode.
@export_range(2.0, 30.0, 0.5, "suffix:m") var arrival_radius: float = 8.0

@export_group("Belohnung")
@export var episode_xp: int = 60
@export var episode_batzen: int = 15
## Das Finale einer Geschichte bringt mehr und einen Gegenstand aus finale_items.
@export var finale_xp: int = 150
@export var finale_batzen: int = 40
@export var finale_items: Array[ItemData] = []
@export var discovery_xp: int = 35
@export var discovery_batzen: int = 10

@export_group("Chronik")
## So viele abgeschlossene Geschichten bleiben in der Chronik des Spielers (Tagebuch).
@export_range(1, 200) var chronicle_size: int = 30
