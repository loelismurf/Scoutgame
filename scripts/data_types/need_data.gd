# Ein Bedürfnis (E-008, Konzept 4 «Bedürfnisse»). Dateien: data/needs/*.tres. Im Moment nur «energy».
#
# Feste Regeln: kein Tod, keine Ohnmacht, kein Gegenstandsverlust, KEINE Abnahme offline – der Wert
# ändert sich nur durch Tätigkeiten im Spiel. Neues Bedürfnis = neue Datei (+ evtl. kleine Wirkung im Code).
class_name NeedData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Höchstwert (und Startwert eines neuen Spielers).
@export var max_value: float = 0.0
## Darunter gilt das Bedürfnis als «niedrig» (Hinweis + milde Wirkung).
@export var low_threshold: float = 0.0
## Was Tätigkeiten kosten: Tätigkeit → Abzug. Bekannte Tätigkeiten:
## gather, craft, build, job_step, deed_step
@export var activity_costs: Dictionary[String, float] = {}
## So viel gibt eine Rast (Bank, Baumstamm am Feuer).
@export var rest_amount: float = 0.0
## Bei niedrigem Wert: Faktor für Gehen und Rennen (1.0 = keine Wirkung).
@export_range(0.1, 1.0, 0.05) var low_speed_factor: float = 1.0
## Gehört das Bedürfnis zu denen, die der Schalter «Entspannt» abschaltet? (Energie: nein)
@export var relaxed_mode_disables: bool = false
