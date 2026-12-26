# Einladungscode des Servers (ServerAccess).
extends GutTest


func test_codes_are_random_and_readable() -> void:
	var first := ServerAccess.new()
	var second := ServerAccess.new()
	assert_ne(first.code, second.code)
	assert_eq(first.code.length(), ServerAccess.CODE_LENGTH)
	for character: String in first.code:
		assert_true(character in ServerAccess.ALPHABET)


func test_only_the_right_code_is_admitted() -> void:
	var access := ServerAccess.new()
	assert_true(access.admits(access.code))
	assert_true(access.admits(" " + access.shown_code().to_lower() + " "), "Schreibweise ist egal")
	assert_false(access.admits(""))
	assert_false(access.admits(access.code.left(7)))
	var old_code: String = access.code
	access.renew()
	assert_false(access.admits(old_code), "nach dem Erneuern gilt der alte nicht mehr")
	access.invite_required = false
	assert_true(access.admits(""))


func test_survives_saving_and_repairs_nonsense() -> void:
	var access := ServerAccess.new()
	access.invite_required = false
	var loaded: ServerAccess = ServerAccess.from_dict(JSON.parse_string(JSON.stringify(access.to_dict())))
	assert_eq(loaded.code, access.code)
	assert_false(loaded.invite_required)
	assert_eq(ServerAccess.from_dict({"code": "x"}).code.length(), ServerAccess.CODE_LENGTH)
	assert_true(ServerAccess.from_dict({}).invite_required, "ohne Angabe ist der Server geschützt")


func test_command_line() -> void:
	var access := ServerAccess.new()
	access.apply_arguments(["--invite-code=fuch-s234"])
	assert_eq(access.code, "FUCHS234")
	access.apply_arguments(["--new-invite", "--open"])
	assert_ne(access.code, "FUCHS234")
	assert_false(access.invite_required)
