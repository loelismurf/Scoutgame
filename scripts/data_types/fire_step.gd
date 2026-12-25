# Ein Handgriff im Feuer-Minispiel (Teil von FireGameData, data/minigames/feuer.tres).
class_name FireStep
extends Resource

@export var id: String = ""
## Text auf dem Knopf, z. B. «Wasser bereitstellen».
@export var display_name: String = ""
## Rückmeldung, wenn der Handgriff richtig war.
@export_multiline var description: String = ""
## Erklärung, wenn es dafür noch zu früh ist (oder der Handgriff gar nicht taugt).
@export_multiline var explanation: String = ""
## IDs der Handgriffe, die vorher erledigt sein müssen.
@export var needs: Array[String] = []
## true = taugt nie, z. B. nasse Äste. Man lernt nur, warum.
@export var is_wrong: bool = false
