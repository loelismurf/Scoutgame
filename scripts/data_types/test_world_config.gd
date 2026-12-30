# Werte der Testwelt (data/testing/test_world.tres). Sie gelten nur dort, nie in einem echten Spielstand.
class_name TestWorldConfig
extends Resource

@export_group("Beim Start")
## Kapitel 1 gilt als erledigt: Karte, Reisebefehle und Strassen aus dem Tal sind offen, die Einleitung entfällt.
@export var skips_training: bool = true
## Stufe aller Fähigkeiten.
@export_range(1, 10) var skill_level: int = 10
@export_range(0, 100000) var batzen: int = 5000

@export_group("Testfenster")
## So viele Batzen gibt der Knopf.
@export_range(1, 100000) var batzen_step: int = 1000
## So viele gibt ein Klick auf einen Gegenstand (Werkzeuge und Einzelstücke: immer eins).
@export_range(1, 99) var item_step: int = 20
