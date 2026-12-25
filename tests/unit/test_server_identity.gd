# Ausweis des Servers und Zugangsschlüssel im Profil (ServerIdentity, ClientProfile).
extends GutTest

const PROFILE: String = "user://profile_identity_test.json"
const OLD_ADDRESS: String = "192.168.1.20:24680"
const NEW_ADDRESS: String = "10.0.0.5:24680"

var _identity: ServerIdentity


func before_all() -> void:
	_identity = ServerIdentity.create()


func before_each() -> void:
	ClientProfile.path_override = PROFILE
	ClientProfile.delete()


func after_each() -> void:
	ClientProfile.delete()
	ClientProfile.path_override = ""


func _id_of(identity: ServerIdentity) -> String:
	var question: PackedByteArray = ServerIdentity.new_question()
	return ServerIdentity.verified_id(identity.public_key(), question, identity.sign_question(question))


func test_identity_stays_the_same_after_saving() -> void:
	var data: Dictionary = JSON.parse_string(JSON.stringify(_identity.to_dict()))
	assert_ne(_id_of(_identity), "")
	assert_eq(_id_of(ServerIdentity.from_dict(data)), _id_of(_identity))


func test_copied_public_key_is_not_enough() -> void:
	var impostor: ServerIdentity = ServerIdentity.create()
	var question: PackedByteArray = ServerIdentity.new_question()
	assert_eq(ServerIdentity.verified_id(_identity.public_key(), question, impostor.sign_question(question)), "")


func test_old_answer_does_not_fit_a_new_question() -> void:
	var old_answer: PackedByteArray = _identity.sign_question(ServerIdentity.new_question())
	assert_eq(ServerIdentity.verified_id(_identity.public_key(), ServerIdentity.new_question(), old_answer), "")


func test_nonsense_is_refused() -> void:
	assert_eq(ServerIdentity.verified_id("quatsch", ServerIdentity.new_question(), PackedByteArray([1])), "")
	assert_eq(_identity.sign_question(PackedByteArray([1, 2])).size(), 0)
	assert_null(ServerIdentity.from_dict({}))


func test_key_is_found_at_a_new_address() -> void:
	ClientProfile.set_access_key("server_a", OLD_ADDRESS, "schluessel")
	assert_eq(ClientProfile.get_access_key("server_a", NEW_ADDRESS), "schluessel")
	assert_eq(ClientProfile.get_access_key("server_b", OLD_ADDRESS), "", "ein anderer Server an der alten Adresse bekommt ihn nicht")


func test_old_profile_moves_from_address_to_identity() -> void:
	ClientProfile.set_access_key("", OLD_ADDRESS, "alt")  # so sahen Profile bisher aus
	assert_eq(ClientProfile.get_access_key("server_a", OLD_ADDRESS), "alt")
	ClientProfile.set_access_key("server_a", OLD_ADDRESS, "alt")
	assert_eq(ClientProfile.get_access_key("server_a", NEW_ADDRESS), "alt")
	assert_eq(ClientProfile.get_access_key("server_b", OLD_ADDRESS), "")


func test_key_of_another_server_is_never_overwritten() -> void:
	ClientProfile.set_access_key("", OLD_ADDRESS, "von_a")
	ClientProfile.set_access_key("server_b", OLD_ADDRESS, "von_b")
	assert_eq(ClientProfile.get_access_key("server_a", OLD_ADDRESS), "von_a")
