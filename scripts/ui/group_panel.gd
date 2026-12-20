# Spielgruppen-Fenster (Taste K): wer ist in der Gruppe, Mitspielende in der Nähe einladen, Einladung
# annehmen, Gruppe verlassen – und die eigene NPC-Begleitung. Alles geht als Anfrage an den Server
# (Client.group, Client.companion); das Fenster zeigt nur den Stand.
class_name GroupPanel
extends MenuPanel


func _ready() -> void:
	panel_width = 620.0
	super._ready()
	set_title("Spielgruppe")
	Client.group_changed.connect(func() -> void:
		if visible:
			refresh())


func refresh() -> void:
	clear_content()
	var view: Dictionary = Client.get_group()
	var invite: Dictionary = view.get("invite", {})
	if not invite.is_empty():
		add_content(make_label(tr("%s lädt dich in die Gruppe ein.") % invite["name"], 18))
		var answers := HBoxContainer.new()
		for choice: Array in [[tr("Annehmen"), true], [tr("Ablehnen"), false]]:
			var button := Button.new()
			button.text = choice[0]
			button.pressed.connect(Client.group.bind("answer", [choice[1]]))
			answers.add_child(button)
		add_content(answers)
	var members: Array = view.get("members", [])
	if members.is_empty():
		add_content(make_label(tr("Du bist allein unterwegs. Gruppen sind für eine Spielsitzung: Lade Mitspielende in der Nähe ein."), 16))
	else:
		add_content(make_label(tr("In deiner Gruppe:"), 18))
		for member: Dictionary in members:
			add_content(make_label("• %s" % member["name"], 16))
		add_content(make_label(tr("Gruppenaufgaben: Ansprechen und Benutzen zählt für alle in der Nähe, dazu ein kleiner Teamwork-Bonus."), 14))
		var leave := Button.new()
		leave.text = tr("Gruppe verlassen")
		leave.pressed.connect(Client.group.bind("leave", []))
		add_content(leave)
	_show_nearby(members)
	_show_companion()


# Mitspielende in Einladungsweite (nur wer nicht schon in der eigenen Gruppe ist).
func _show_nearby(members: Array) -> void:
	var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
	var me: Node3D = get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	if sync == null or me == null:
		return
	var in_group: Array = members.map(func(member: Dictionary) -> int: return int(member["id"]))
	var nearby: Array[int] = []
	for peer_id: int in sync.get_avatar_ids():
		var avatar: Node3D = sync.get_avatar(peer_id)
		if avatar != null and not peer_id in in_group \
				and avatar.global_position.distance_to(me.global_position) <= GameData.groups.invite_radius:
			nearby.append(peer_id)
	if nearby.is_empty():
		return
	add_content(make_label(tr("In der Nähe:"), 18))
	for peer_id: int in nearby:
		var row := HBoxContainer.new()
		var label := make_label(sync.name_of(peer_id), 16)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button := Button.new()
		button.text = tr("Einladen")
		button.pressed.connect(Client.group.bind("invite", [peer_id]))
		row.add_child(button)
		add_content(row)


func _show_companion() -> void:
	var companions: CompanionManager = get_tree().get_first_node_in_group(CompanionManager.GROUP) as CompanionManager
	if companions == null:
		return
	var my_id: int = multiplayer.get_unique_id() if Client.is_remote() else Server.LOCAL_PLAYER_ID
	var figure: Npc = companions.companion_of(my_id)
	if figure == null:
		add_content(make_label(tr("Allein bei einer Koop-Mission? Sprich Luca oder Ayla an – sie kommen mit."), 14))
		return
	add_content(make_label(tr("Begleitung: %s") % figure.data.display_name, 16))
	var dismiss := Button.new()
	dismiss.text = tr("Danke, du kannst zurück.")
	dismiss.pressed.connect(Client.companion.bind("dismiss", ""))
	add_content(dismiss)
