# Schaukasten für Blender-Modelle (Abnahme, documentation/grafik/copilot-auftrag-objekte.md Abschnitt 8):
# alle .glb aus assets/models/<bereich>/ in Reihen, am Anfang jeder Reihe die Referenzfigur 1,70 m.
# Die Modelle zeigen mit der Vorderseite (−Z) zur Kamera.
# Die Ansicht wechselt zwischen Mittag, Abend und Nacht, jeweils aus der Ferne und von nah.
# Neue Modelle erscheinen automatisch (nach dem Import durch Godot).
#
# Bilder erzeugen (braucht Grafikkarte, nicht --headless):
#   godot --path . --resolution 1280x720 --write-movie <ordner>/models.png --fixed-fps 10 --quit-after 60 res://tests/art/model_showcase.tscn
# Je 10 gezeichnete Bilder pro Ansicht: 9 Mittag fern, 19 Mittag nah, 29 Abend fern, 39 Abend nah, 49 Nacht fern, 59 Nacht nah.
# Nur einen Bereich zeigen: «-- --bereich=vegetation» ans Ende anhängen.
# Jedes Modell einzeln und formatfüllend: «-- --einzeln» (10 Bilder pro Modell, --quit-after entsprechend erhöhen).
extends Node3D

const MODELS_DIR: String = "res://assets/models/"
const REFERENCE_FIGURE: String = "res://assets/models/reference/ref_figure_170.glb"
const ROW_SPACING: float = 8.0
const SINGLE_ROW_SPACING: float = 40.0
const MODEL_GAP: float = 1.5
const FRAMES_PER_VIEW: int = 10

## Tageszeiten: [Name, Sonnenneigung in Grad, Sonnenstärke, Sonnenfarbe, Umgebungslicht-Stärke]
const TIMES: Array = [
	["Mittag", -60.0, 1.0, Color(1.0, 0.98, 0.94), 1.0],
	["Abend", -12.0, 0.8, Color(1.0, 0.72, 0.45), 0.6],
	["Nacht", -35.0, 0.15, Color(0.55, 0.65, 1.0), 0.3],
]

@onready var _camera: Camera3D = $Camera3D
@onready var _sun: DirectionalLight3D = $Sun
@onready var _environment: Environment = ($WorldEnvironment as WorldEnvironment).environment
@onready var _time_label: Label = $Overlay/TimeLabel

var _width: float = 0.0
var _rows: int = 0
## Mit --einzeln: Grösse und Ort jedes Modells, die Kamera besucht eines nach dem anderen.
var _single_views: Array[AABB] = []
var _single_titles: PackedStringArray = []
var _show_singles: bool = false


func _ready() -> void:
	var only_area: String = _area_from_command_line()
	_show_singles = OS.get_cmdline_user_args().has("--einzeln")
	var areas: PackedStringArray = []
	if DirAccess.dir_exists_absolute(MODELS_DIR):
		areas = DirAccess.get_directories_at(MODELS_DIR)
	for area: String in areas:
		if area == "source" or (not only_area.is_empty() and area != only_area):
			continue
		_place_row(area, (SINGLE_ROW_SPACING if _show_singles else ROW_SPACING) * _rows)
		_rows += 1
	_show(0)


func _process(_delta: float) -> void:
	# Gezählt werden gezeichnete Bilder, damit die Nummern beim Bilder-Erzeugen (--write-movie) stimmen.
	if _show_singles:
		_show_single(mini(Engine.get_frames_drawn() / FRAMES_PER_VIEW, _single_views.size() - 1))
		return
	_show(mini(Engine.get_frames_drawn() / FRAMES_PER_VIEW, TIMES.size() * 2 - 1))


## Ansicht «index»: gerade = aus der Ferne, ungerade = nah an der ersten Reihe.
func _show(index: int) -> void:
	var time: Array = TIMES[index / 2]
	_sun.rotation_degrees = Vector3(time[1], 150.0, 0.0)
	_sun.light_energy = time[2]
	_sun.light_color = time[3]
	_environment.ambient_light_energy = time[4]
	_environment.background_energy_multiplier = time[4]
	var far: bool = index % 2 == 0
	_time_label.text = "%s – %s" % [time[0], "fern" if far else "nah"]
	var center_x: float = _width / 2.0
	if far:
		var depth: float = ROW_SPACING * maxi(_rows - 1, 0)
		_camera.position = Vector3(center_x, 4.0 + depth * 0.5 + _width * 0.2, -6.0 - _width * 0.3)
		_camera.look_at(Vector3(center_x, 0.8, depth / 2.0))
	else:
		_camera.position = Vector3(1.5, 1.5, -3.0)
		_camera.look_at(Vector3(0.8, 1.0, 0.0))


## Ein Modell am Mittag, schräg von vorn, so nah, dass es das Bild füllt.
func _show_single(index: int) -> void:
	_show(0)
	var bounds: AABB = _single_views[index]
	var distance: float = maxf(bounds.size.length() * 1.15, 0.8)
	_camera.position = bounds.get_center() + Vector3(-0.45, 0.3, -1.0).normalized() * distance
	_camera.look_at(bounds.get_center())
	_time_label.text = _single_titles[index]


func _place_row(area: String, z: float) -> void:
	_add_label(area, Vector3(-2.0, 0.3, z), 0.02)
	var x: float = 0.0
	x = _place_model(REFERENCE_FIGURE, x, z, "1,70 m")
	for path: String in ArtStandards.model_files(MODELS_DIR + area):
		if path != REFERENCE_FIGURE:
			x = _place_model(path, x, z, path.get_file().get_basename())
	_width = maxf(_width, x)


## Stellt ein Modell mit der linken Kante auf «x» und gibt die nächste freie Stelle zurück.
func _place_model(path: String, x: float, z: float, title: String) -> float:
	var model: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	var bounds: AABB = ArtStandards.mesh_bounds(model)
	model.position = Vector3(x - bounds.position.x, 0.0, z)
	add_child(model)
	_single_views.append(AABB(bounds.position + model.position, bounds.size))
	_single_titles.append(title)
	_add_label(title, Vector3(x + bounds.size.x / 2.0, bounds.end.y + 0.3, z), 0.006)
	return x + bounds.size.x + (SINGLE_ROW_SPACING if _show_singles else MODEL_GAP)


func _add_label(text: String, where: Vector3, size: float) -> void:
	if _show_singles:
		return  # Der Name steht oben links, Schilder würden das Modell verdecken.
	var label: Label3D = Label3D.new()
	label.text = text
	label.position = where
	label.pixel_size = size
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 12
	add_child(label)


func _area_from_command_line() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--bereich="):
			return argument.trim_prefix("--bereich=")
	return ""
