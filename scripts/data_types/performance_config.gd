# Werte für den Leistungstest beim ersten Programmstart (PerformanceTest). Datei: data/balancing/performance_test.tres.
#
# Der Test misst, wie lange die Grafikkarte an einem Bild der immer gleichen Szene zeichnet und wie lange der Prozessor an einer
# festen Aufgabe rechnet. Die Grenzen sagen, bis zu welcher Zeit es ein Profil gibt: Vector2(Grafikkarte, Prozessor) in Millisekunden. Die Listen gehen vom sparsamsten zum schönsten
# Profil. Das letzte, das beide Grenzen einhält, gilt; das erste gilt immer.
# Wie die Grenzen entstanden sind und wie man sie neu bestimmt: documentation/architecture/grafikprofile.md.
class_name PerformanceConfig
extends Resource

@export_group("Grenzen pro Renderer (Profil → Grafikkarte ms, Prozessor ms)")
@export var forward_plus_limits: Dictionary[String, Vector2] = {}
@export var compatibility_limits: Dictionary[String, Vector2] = {}
@export var mobile_limits: Dictionary[String, Vector2] = {}

@export_group("Ablauf")
## So lange wird gemessen.
@export_range(0.0, 30.0, 0.5, "suffix:s") var measure_seconds: float = 0.0
## So lange darf die Vorbereitung (Modelle laden, Shader übersetzen) höchstens dauern.
@export_range(0.0, 120.0, 1.0, "suffix:s") var max_warm_seconds: float = 0.0

## Auf Handy und Tablet höchstens so viele Bilder pro Sekunde, auch wenn das Profil mehr erlaubt (Wärme, Akku).
@export_range(0, 120) var mobile_fps_limit: int = 0

@export_group("Testszene")
## Grösse des Bildes. Fest, damit der Bildschirm keine Rolle spielt.
@export var picture_size: Vector2i = Vector2i.ZERO
@export var tree_models: Array[PackedScene] = []
@export_range(0, 5000) var tree_count: int = 0
@export var grass_model: PackedScene
@export_range(0, 100000) var grass_count: int = 0


func limits_for(renderer: String) -> Dictionary[String, Vector2]:
	match renderer:
		GraphicsProfile.COMPATIBILITY:
			return compatibility_limits
		GraphicsProfile.MOBILE:
			return mobile_limits
	return forward_plus_limits


## Das schönste Profil, das mit diesen Zeiten flüssig läuft. offered: was dieses Gerät anbieten kann (Graphics.profiles).
func choose(renderer: String, gpu_ms: float, cpu_ms: float, offered: Array[GraphicsProfile]) -> String:
	var limits: Dictionary[String, Vector2] = limits_for(renderer)
	var chosen: String = ""
	for id: String in limits:
		var is_offered: bool = offered.any(func(profile: GraphicsProfile) -> bool: return profile.id == id)
		if is_offered and (chosen.is_empty() or (gpu_ms <= limits[id].x and cpu_ms <= limits[id].y)):
			chosen = id
	return chosen
