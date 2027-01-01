# Eine Vorbereitung für die Testwelt (data/testing/setups/*.tres): Ein Klick im Testfenster gibt alles Nötige und stellt die
# Figur an den richtigen Ort. Neue Vorbereitung: Datei kopieren, Felder anpassen, fertig. Kein Code nötig.
# Benutzt von TestWorld.run (scripts/debug/test_world.gd).
class_name TestSetup
extends Resource

## Kurzname, auch für den Direktstart «-- --testwelt=gitarre».
@export var id: String = ""
@export var display_name: String = ""
## Was man hier ausprobieren kann. Steht am Knopf und nach dem Klick oben im Bild.
@export_multiline var hint: String = ""
## Reihenfolge im Fenster.
@export var order: int = 0
## So viel davon liegt danach mindestens im Rucksack.
@export var items: Array[ItemAmount] = []

@export_group("Ort")
## Objekt in der Welt (Pfad ab scenes/world/tannental.tscn). «.» = Mitte des Tannentals.
@export var anchor: NodePath = ^"."
## So weit davon steht die Figur (Meter, x nach Osten, z nach Süden). Nie tiefer als der Boden.
@export var offset: Vector3 = Vector3.ZERO
## Blickrichtung: 0 = Norden, 90 = Westen, −90 = Osten, 180 = Süden.
@export_range(-180.0, 180.0, 1.0, "suffix:°") var yaw_degrees: float = 0.0
## Dieses Interactable (Pfad ab anchor) benutzt die Figur gleich selbst, z. B. die Leihgitarre. Leer = nur hingehen.
@export var use_path: NodePath = ^""
## Hier beginnt gleich eine Runde (Fangtest). Leer = keine. Dann gilt ihr Startplatz statt anchor und offset.
@export var round_data: RoundData
