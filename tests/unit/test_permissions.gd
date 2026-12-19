# Rechteprüfung (scripts/save/permissions.gd, Persistenzmodell Abschnitt 3).
extends GutTest

const ANNA: String = "aaaaaaaa-0000-4000-8000-000000000001"
const BEN: String = "bbbbbbbb-0000-4000-8000-000000000002"


func test_owner_may_modify() -> void:
	assert_true(Permissions.can_modify(Permissions.player_owner(ANNA), Permissions.ACCESS_OWNER, ANNA))


func test_others_need_permission() -> void:
	assert_false(Permissions.can_modify(Permissions.player_owner(ANNA), Permissions.ACCESS_OWNER, BEN))
	assert_true(Permissions.can_modify(Permissions.player_owner(ANNA), Permissions.ACCESS_ALL, BEN),
		"freigegeben für alle")


func test_world_and_departments_are_protected() -> void:
	assert_false(Permissions.can_modify(Permissions.OWNER_WORLD, Permissions.ACCESS_ALL, ANNA))
	assert_false(Permissions.can_modify("department:falkennest", Permissions.ACCESS_ALL, ANNA),
		"Abteilungsrechte kommen mit dem Vereinssystem")


func test_unknown_player_may_nothing() -> void:
	assert_false(Permissions.can_modify(Permissions.player_owner(""), Permissions.ACCESS_OWNER, ""))


func test_denial_texts_are_friendly() -> void:
	assert_string_contains(Permissions.explain_denial(Permissions.player_owner(ANNA)), "jemand anderem")
	assert_string_contains(Permissions.explain_denial(Permissions.OWNER_WORLD), "allen")
