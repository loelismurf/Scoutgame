# Ein Haus, das in den Dörfern des offenen Landes stehen kann (WildlandData.houses).
class_name VillageHouse
extends Resource

@export var scene: PackedScene
## Halbe Breite und halbe Tiefe in Metern. Die Tür liegt in der Mitte der Vorderseite (−Z).
@export var half_size: Vector2 = Vector2(4, 4)
## Oberer Rand des Kamins (aus ihm raucht es); (0, 0, 0) = kein Rauch.
@export var chimney: Vector3 = Vector3.ZERO
## Schild an der Vorderwand (z. B. «Bäckerei») und seine Lage.
@export var sign_scene: PackedScene
@export var sign_position: Vector3 = Vector3.ZERO
## Höchstens einmal pro Dorf (Laden, Gasthaus …). Solche Häuser stehen zuerst, nahe beim Platz.
@export var only_once: bool = false
## Steht in Dörfern im Tal bzw. in Alpdörfern (über WildlandData.alpine_height).
@export var in_valley: bool = true
@export var in_alps: bool = false
