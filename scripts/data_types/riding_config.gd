# Alle Zahlen rund ums Reiten: Gangarten, Pflege, Miete, Reitbeteiligung und Ställe. Datei: data/balancing/riding.tres.
class_name RidingConfig
extends Resource

@export_group("Gangarten")
## Tempo von Schritt, Trab, Galopp und Renngalopp (Meter pro Sekunde).
@export var gait_speeds: PackedFloat32Array = [1.9, 4.4, 7.6, 11.5]
@export var gait_names: Array[String] = ["Schritt", "Trab", "Galopp", "Renngalopp"]
## Weg pro Durchlauf der Bewegung (Meter). Steht beim Bauen des Modells in der Ausgabe; stimmt er nicht, rutschen die Hufe.
@export var gait_strides: PackedFloat32Array = [1.066, 2.488, 3.163, 3.819]
@export var back_speed: float = 1.1
## Beschleunigen, ausrollen lassen und bremsen (m/s²).
@export var acceleration: float = 4.5
@export var slowing: float = 2.5
@export var braking: float = 8.0
## Drehung pro Sekunde im Stehen und im schnellsten Galopp (Grad).
@export var turn_slow_deg: float = 110.0
@export var turn_fast_deg: float = 48.0
## Wie schnell das Pferd der Hilfe folgt.
@export var turn_smoothing: float = 5.0
@export var jump_velocity: float = 5.6
## Zum Springen muss es mindestens so schnell sein (m/s).
@export var jump_min_speed: float = 3.5
## Tiefer geht das Pferd nicht ins Wasser (Meter).
@export var wade_depth: float = 0.9
## Kollisionskapsel von Pferd und Figur zusammen (Meter).
@export var body_radius: float = 0.55
@export var body_height: float = 2.4
## Kamera: Blickhöhe, zusätzlicher Abstand und wie schnell sie hinter das Pferd schwenkt.
@export var camera_height: float = 2.35
@export var camera_extra_distance: float = 2.0
@export var camera_turn_speed: float = 1.6
## So lange nach einer Mausbewegung bleibt die Kamera, wo man sie hingedreht hat (Sekunden).
@export var camera_pause_seconds: float = 2.0

@export_group("Ausdauer")
## Sekunden Renngalopp mit voller Ausdauer.
@export var stamina_seconds: float = 22.0
## Der ruhige Galopp braucht nur diesen Anteil.
@export_range(0.0, 1.0, 0.05) var canter_share: float = 0.25
## Sekunden bis zur vollen Ausdauer im Stehen oder Schritt.
@export var recover_seconds: float = 16.0
## Kosten eines Sprungs (Anteil der ganzen Ausdauer).
@export_range(0.0, 1.0, 0.01) var jump_cost: float = 0.08

@export_group("Pflege")
## Nach so vielen gerittenen Metern ist ein volles Pferd hungrig, dreckig, sind die Hufe voll. Nur Reiten zählt, nie die Zeit.
@export var food_meters: float = 6000.0
@export var clean_meters: float = 5000.0
@export var hooves_meters: float = 7000.0
## So viel bringt einmal füttern, putzen, Hufe auskratzen (Anteil).
@export_range(0.05, 1.0, 0.05) var care_step: float = 0.35
## Kosten für eine Portion Heu (Batzen). Putzen und Hufe auskratzen kosten nichts.
@export var feed_price: int = 2
## Darunter mag das Pferd nicht mehr galoppieren.
@export_range(0.0, 1.0, 0.05) var tired_below: float = 0.15
## Ab diesem Wert gilt es als gut gepflegt.
@export_range(0.0, 1.0, 0.05) var well_kept_from: float = 0.8
## Sekunden zwischen zwei Handgriffen.
@export var care_pause_seconds: float = 0.8

@export_group("Vertrauen")
## Vertrauen (0–1) pro Handgriff und pro 100 gerittene Meter.
@export var bond_per_care: float = 0.01
@export var bond_per_100_meters: float = 0.002
## So viel ausdauernder ist ein Pferd, das einem ganz vertraut.
@export var bond_stamina: float = 0.3

@export_group("Miete und Verkauf")
@export var rent_price: int = 12
## Mietdauer in Spielstunden.
@export var rent_hours: float = 24.0
## Anteil des Preises, den der Stall beim Zurückgeben zahlt.
@export_range(0.0, 1.0, 0.05) var sell_share: float = 0.7
@export_range(1, 20) var max_owned: int = 6
@export var name_min_length: int = 2
@export var name_max_length: int = 16

@export_group("Reitbeteiligung")
## Beitrag pro Reittag (Batzen): kleinster und grösster Wert.
@export var share_fee_range: Vector2i = Vector2i(2, 12)
## So viele Reittage pro Woche (kleinste und grösste Zahl).
@export var share_days_range: Vector2i = Vector2i(2, 5)
## Wer das Pferd vor dem Reiten ganz pflegt, zahlt nur diesen Anteil.
@export_range(0.0, 1.0, 0.05) var care_discount: float = 0.5
## So viele Beteiligungen kann man gleichzeitig haben.
@export_range(1, 10) var max_shares: int = 2
## Nach so vielen Spielstunden meldet sich jemand aus dem Dorf auf ein Inserat, falls niemand anders mitmacht.
@export var villager_answer_hours: float = 12.0
## Mehr zahlt im Dorf niemand (Batzen pro Reittag). Teurere Inserate sind nur für Mitspielende.
@export var villager_max_fee: int = 6
## So gut gepflegt ist das Pferd nach dem Reittag dieser Person.
@export_range(0.0, 1.0, 0.05) var villager_care: float = 0.9
@export var villager_names: Array[String] = []

@export_group("Ställe")
## Pferde pro Stall: zum Kaufen, zum Mieten, für eine Beteiligung.
@export var for_sale: int = 3
@export var for_rent: int = 2
@export var for_share: int = 2
@export var horse_names: Array[String] = []
## Pferde, die man vor dem Stall sieht.
@export var visible_horses: int = 3
## Zubehör, das ein Miet- oder Beteiligungspferd mitbringt, und was zu jedem gekauften Pferd gehört (TackData.id).
@export var stable_tack: Array[String] = []
@export var starter_tack: Array[String] = []
## Geliehener Reithelm für alle, die keinen eigenen haben (TackData.id).
@export var loan_helmet: String = "reithelm"
## So nah muss man am Stall sein (Meter).
@export var stable_reach: float = 9.0
## So nah am Pferd kann man aufsteigen.
@export var mount_reach: float = 4.5
## Von so weit weg kommt das Pferd auf den Pfiff (Meter).
@export var call_reach: float = 400.0
## So weit neben dem Pferd steht man nach dem Absteigen (Meter).
@export var dismount_step: float = 1.1
## Wo es nach dem Pfiff ankommt (Meter neben der Figur).
@export var call_distance: float = 3.0
## Mit der Erlaubnis eines Stalls darf man die Pferde in diesem Umkreis streicheln.
@export var petting_reach: float = 600.0
