# Spielgruppen-Fenster (Taste K): wer ist in der Gruppe, Mitspielende in der Nähe einladen, Einladung
# annehmen, Gruppe verlassen, schenken und tauschen, die eigene NPC-Begleitung – und Stummschalten, Blockieren, Melden. Alles geht als Anfrage an den Server
# (Client.group, Client.companion); das Fenster zeigt nur den Stand.
class_name GroupPanel
extends MenuPanel

## «Schenken» gedrückt: Das HUD öffnet das Fenster dazu (TradePanel).
signal gift_requested(player_id: int, player_name: String)


func _ready() -> void:
	panel_width = 900.0
	super._ready()
	set_title("Spielgruppe")
	for changed: Signal in [Client.group_changed, Client.safety_changed]:
		changed.connect(func() -> void:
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


# Mitspielende in der Nähe: einladen, stummschalten, blockieren, melden.
func _show_nearby(members: Array) -> void:
	var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
	var me: Node3D = get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	if sync == null or me == null:
		return
	var in_group: Array = members.map(func(member: Dictionary) -> int: return int(member["id"]))
	var safety: Dictionary = Client.get_safety()
	var nearby: Array[int] = []
	for peer_id: int in sync.get_avatar_ids():
		var avatar: Node3D = sync.get_avatar(peer_id)
		if avatar != null and avatar.global_position.distance_to(me.global_position) <= GameData.groups.invite_radius:
			nearby.append(peer_id)
	if nearby.is_empty():
		return
	add_content(make_label(tr("In der Nähe:"), 18))
	for peer_id: int in nearby:
		var muted: bool = peer_id in safety.get("muted", [])
		var blocked: bool = peer_id in safety.get("blocked", [])
		var row := HBoxContainer.new()
		var label := make_label(sync.name_of(peer_id), 16)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		if not peer_id in in_group and not blocked:
			row.add_child(_button(tr("Einladen"), Client.group.bind("invite", [peer_id])))
		if not blocked:
			row.add_child(_button(tr("Schenken"), gift_requested.emit.bind(peer_id, sync.name_of(peer_id))))
			row.add_child(_button(tr("Tauschen"), Client.trade.bind("invite", [peer_id])))
		row.add_child(_button(tr("Laut") if muted else tr("Stumm"), Client.safety.bind("mute", peer_id, not muted)))
		row.add_child(_button(tr("Freigeben") if blocked else tr("Blockieren"), Client.safety.bind("block", peer_id, not blocked)))
		var report := MenuButton.new()
		report.text = tr("Melden …")
		report.flat = false
		for reason: String in GameData.chat.report_reasons:
			report.get_popup().add_item(tr(reason))
		report.get_popup().index_pressed.connect(func(index: int) -> void:
			Client.safety("report", peer_id, GameData.chat.report_reasons[index]))
		row.add_child(report)
		add_content(row)
	add_content(make_label(tr("Stumm: Chat und Emotes ausblenden. Blockieren: ihr seht und hört euch nicht mehr und könnt euch weder einladen noch etwas schenken."), 13))


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	return button


func _show_companion() -> void:
	var companions: CompanionManager = get_tree().get_first_node_in_group(CompanionManager.GROUP) as CompanionManager
	if companions == null:
		return
	var figure: Npc = companions.companion_of(Client.my_id())
	if figure == null:
		add_content(make_label(tr("Allein bei einer Koop-Mission? Sprich Luca oder Ayla an – sie kommen mit."), 14))
		return
	add_content(make_label(tr("Begleitung: %s") % figure.data.display_name, 16))
	var dismiss := Button.new()
	dismiss.text = tr("Danke, du kannst zurück.")
	dismiss.pressed.connect(Client.companion.bind("dismiss", ""))
	add_content(dismiss)
