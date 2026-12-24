# Rechteprüfung (scripts/save/permissions.gd, Persistenzmodell Abschnitt 3).
extends GutTest

const ANNA: String = "aaaaaaaa-0000-4000-8000-000000000001"
const BEN: String = "bbbbbbbb-0000-4000-8000-000000000002"


func test_owner_may_modify() -> void:
	assert_true(Permissions.can_modify(Permissions.player_owner(ANNA), ANNA))


func test_others_may_not() -> void:
	assert_false(Permissions.can_modify(Permissions.player_owner(ANNA), BEN))


func test_sharing_is_for_helping_not_for_dismantling() -> void:
	assert_true(Permissions.can_help(Permissions.player_owner(ANNA), Permissions.ACCESS_ALL, BEN))
	assert_false(Permissions.can_modify(Permissions.player_owner(ANNA), BEN))


func test_camp_belongs_to_its_leader() -> void:
	assert_true(Permissions.can_modify(Permissions.camp_owner(ANNA), ANNA))
	assert_false(Permissions.can_modify(Permissions.camp_owner(ANNA), BEN))


func test_world_and_departments_are_protected() -> void:
	assert_false(Permissions.can_modify(Permissions.OWNER_WORLD, ANNA))
	assert_false(Permissions.can_modify("department:falkennest", ANNA),
		"Abteilungsrechte kommen mit dem Vereinssystem")


func test_unknown_player_may_nothing() -> void:
	assert_false(Permissions.can_modify(Permissions.player_owner(""), ""))


func test_denial_texts_are_friendly() -> void:
	assert_string_contains(Permissions.explain_denial(Permissions.player_owner(ANNA)), "jemand anderem")
	assert_string_contains(Permissions.explain_denial(Permissions.OWNER_WORLD), "allen")
