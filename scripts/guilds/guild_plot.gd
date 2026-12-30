# Ein Materiallagerplatz auf der Abteilungswiese, bis die Abteilung ein Pfadiheim hat. Die Leitung wählt ihn hier aus; danach weht
# am Mast die Fahne in den Krawattenfarben der Abteilung, und das Schild zeigt ihren Namen.
# Ob die Wahl gilt (Rolle, Platz frei), entscheidet der Server (DepartmentRegistry.request_choose_plot).
class_name GuildPlot
extends Node3D

const GROUP: StringName = &"guild_plots"

## ID aus data/balancing/guilds.tres → plots
@export var plot_id: String = ""

@onready var _flag_top: PaletteMesh = $Mast/Model/FlagTop
@onready var _flag_bottom: PaletteMesh = $Mast/Model/FlagBottom
@onready var _sign_label: Label3D = $Sign/Label
@onready var _interactable: Interactable = $Sign/Interactable
@onready var _chest: ClubChest = $ClubChest


func _ready() -> void:
	add_to_group(GROUP)
	($BuildZone as BuildZone).plot_id = plot_id  # hier baut nur die Abteilung, der der Platz gehört
	_chest.plot_id = plot_id
	Client.department_changed.connect(refresh)
	refresh()


## Schild und Fahne nach der Besitzerin des Platzes richten.
func refresh() -> void:
	var owner: Dictionary = Client.get_department_public().get("plots", {}).get(plot_id, {})
	var plot_name: String = tr(String(GameData.guilds.plots.get(plot_id, plot_id)))
	_flag_top.visible = not owner.is_empty()
	_flag_bottom.visible = not owner.is_empty()
	_chest.set_present(not owner.is_empty())
	if owner.is_empty():
		_sign_label.text = tr("%s\nfrei") % plot_name
		_interactable.prompt_text = tr("Als Materiallagerplatz wählen")
		return
	_sign_label.text = "%s\n%s" % [plot_name, owner.get("name", "")]
	_interactable.prompt_text = tr("Materiallagerplatz von %s") % owner.get("name", "")
	var ties: Array = owner.get("tie_colors", [0, 1])
	_flag_top.swatch = GameData.logo_parts.swatch_at(ties[0] if ties.size() > 0 else 0)
	_flag_bottom.swatch = GameData.logo_parts.swatch_at(ties[1] if ties.size() > 1 else 0)


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Client.guild("plot", [plot_id])
