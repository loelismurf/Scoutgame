# Beschreibt, wie sich ein Streu-Objekt der Landschaft (Baum, Feldstein) abbauen lässt und wie es
# nachwächst. Dateien in data/harvest/; eine ScatterLayer verweist im Feld «harvest» darauf.
#
# Ablauf Baum:  fällen → liegt am Boden → zerlegen → Strunk → kleiner Baum → 4 Grössen → ausgewachsen
# Ablauf Stein: ausgraben → weg → nach einer Weile wieder da
class_name HarvestData
extends Resource

@export var id: String = ""
## Wo man das findet, für die Anzeige beim Gegenstand (ItemSources), z. B. «Totholz am Boden im Wald».
@export var find_text: String = ""
## Erster Schritt: Baum fällen, Stein ausgraben.
@export var first_step: HarvestStep
## Zweiter Schritt am gefallenen Stamm. Leer = es bleibt nichts liegen (Steine).
@export var fallen_step: HarvestStep

## Wie stark Ertrag und Arbeit mit der Grösse wachsen: Grösse hoch diesen Wert (0 = überall gleich, 2 = doppelt so gross gibt viermal so viel).
@export_range(0.0, 3.0, 0.1) var size_power: float = 0.0

@export_group("Nachwachsen")
## So lange nach dem Abbauen erscheint der kleine Baum bzw. der neue Stein.
@export_range(1.0, 7200.0, 1.0, "suffix:s") var regrow_seconds: float = 300.0
## Dauer jeder Wachstumsgrösse bis zur nächsten.
@export_range(1.0, 7200.0, 1.0, "suffix:s") var growth_seconds: float = 300.0
## Wachstumsgrössen, die letzte ist ausgewachsen. Leer = sofort in voller Grösse da (Steine).
@export var growth: Array[GrowthStage] = []

@export_group("Aussehen")
## Was bei einem Schlag wegfliegt (EffectLayer: leaves, splinters, sparks, dust; leer = nichts).
@export var hit_effect: StringName = &""
## Geräusch beim letzten Schlag (ID aus data/sounds/): Der Baum fällt, der Stein zerbricht. Leer = keins.
@export var finish_sound: StringName = &""
## Bleibt nach dem Fällen stehen, bis der kleine Baum kommt.
@export var stump_scene: PackedScene
## Teil der Baumhöhe, an dem man den liegenden Stamm zerlegen kann.
@export_range(0.1, 1.0, 0.05) var trunk_share: float = 0.6
## Höhe eines ausgewachsenen Baums bei Grösse 1 (für die Länge des liegenden Stamms).
@export_range(0.0, 40.0, 0.1, "suffix:m") var height: float = 0.0
