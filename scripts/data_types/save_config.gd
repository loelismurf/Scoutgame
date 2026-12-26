# Einstellungen fürs Speichern. Werte in data/balancing/save.tres (E-014: neutrale Standardwerte).
class_name SaveConfig
extends Resource

## Alle wie viele Sekunden der ganze Stand gespeichert wird (Position, Nachwachszeiten …).
## Wertvolles (Rucksack, Quests, Gebäude) steht sofort im Journal.
@export_range(0.0, 600.0, 1.0, "suffix:s") var autosave_seconds: float = 0.0
## Wie viele tägliche Sicherungskopien aufbewahrt werden.
@export_range(0, 60) var backup_days: int = 0
## Alle wie viele Minuten der letzte Stand aufs zweite Gerät kopiert wird (nur mit «--backup-copy», siehe BackupMirror).
@export_range(0.0, 1440.0, 1.0, "suffix:min") var mirror_minutes: float = 0.0
