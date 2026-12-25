# Allgemeine Spielregeln, die keine eigene Datei rechtfertigen (Rucksackgrösse, Reichweiten).
# Werte stehen in data/balancing/rules.tres. Standardwerte bewusst 0 (siehe E-014).
#
# Benutzt von: scripts/multiplayer/server.gd (prüft damit jede Anfrage)
class_name GameRules
extends Resource

@export_group("Rucksack")
## Anzahl Plätze im Rucksack (Konzept: 30, bessere Rucksäcke später bis 45).
@export_range(0, 200) var backpack_slots: int = 0
## Anzahl Plätze in der persönlichen Truhe. Belohnungen haben immer Platz, auch wenn sie voll ist.
@export_range(0, 1000) var chest_slots: int = 0

@export_group("Reichweiten (Prüfung durch den Server)")
## So weit darf eine Figur von einem Objekt entfernt sein, das sie benutzt (Sammeln, Sprechen …).
## Etwas grösser als der Interaktionsradius, damit kleine Verzögerungen nicht stören.
@export_range(0.0, 20.0, 0.1, "suffix:m") var max_use_distance: float = 0.0
## So nah muss eine passende Werkstation sein, um etwas herzustellen.
@export_range(0.0, 20.0, 0.1, "suffix:m") var max_station_distance: float = 0.0
## So weit entfernt darf man etwas bauen.
@export_range(0.0, 50.0, 0.1, "suffix:m") var max_build_distance: float = 0.0

@export_group("Abbauen")
## Zeit zwischen zwei Schlägen beim Fällen, Zerlegen und Abklopfen (Taste gedrückt halten).
@export_range(0.0, 5.0, 0.05, "suffix:s") var hit_interval_seconds: float = 0.0

@export_group("Bauen")
## Anteil der Baukosten, den man beim Abbauen zurückbekommt (Konzept 3: 1.0 = alles –
## Experimentieren wird nicht bestraft).
@export_range(0.0, 1.0, 0.05) var dismantle_refund_ratio: float = 0.0
## So viele Bauten darf eine Person (und ebenso eine Abteilung) im Land stehen haben. Heime und Lagerbauten zählen nicht.
@export_range(0, 200) var max_buildings: int = 0
## Erlaubtes Gefälle unter einem Bau: fester Höhenunterschied plus so viel pro Meter Länge.
@export_range(0.0, 2.0, 0.01, "suffix:m") var max_tilt_base: float = 0.0
@export_range(0.0, 0.5, 0.01) var max_tilt_per_meter: float = 0.0
## Abstand zu Wegen, zu Bach und Schlucht, zu Figuren, Tafeln und Sammelstellen, zur Dorfmitte.
@export_range(0.0, 10.0, 0.1, "suffix:m") var path_gap: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var water_gap: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var object_gap: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:m") var village_center_gap: float = 0.0
