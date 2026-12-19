# Tests für den Spieltest-Modus (scripts/debug/playtest_session.gd) und das Nachfüllen der Sammelpunkte.
extends GutTest

const GATHER_SCENE: PackedScene = preload("res://scenes/world/common/gather_totholz.tscn")

var _session: PlaytestSession


func after_each() -> void:
	if _session != null:
		var path: String = _session.get_log_path()
		_session.free()
		_session = null
		if not path.is_empty():
			DirAccess.remove_absolute(path)


func _make_session(enabled: bool) -> PlaytestSession:
	var session := PlaytestSession.new()
	session.force_enabled = enabled
	add_child(session)
	return session


func _read_log() -> String:
	return FileAccess.get_file_as_string(_session.get_log_path())


func test_off_without_flag() -> void:
	_session = _make_session(false)
	assert_false(_session.is_active(), "ohne --spieltest kein Protokoll")


func test_logs_events_with_timestamp() -> void:
	_session = _make_session(true)
	assert_true(_session.is_active())
	Server.player_notified.emit(Server.LOCAL_PLAYER_ID, "+2 Holz")
	Events.build_mode_changed.emit(true)
	var text: String = _read_log()
	assert_string_contains(text, "00:00  Spieltest gestartet")
	assert_string_contains(text, "Meldung: +2 Holz")
	assert_string_contains(text, "Baumodus an")


func test_marks_stall() -> void:
	_session = _make_session(true)
	_session.stall_seconds = 0.5
	_session.position_interval_seconds = 100.0
	_session._process(0.6)
	assert_string_contains(_read_log(), "!! ")


func test_gather_point_respawn_now() -> void:
	var point := GATHER_SCENE.instantiate() as GatherPoint
	add_child_autofree(point)
	point.deplete()
	assert_false(point.is_available())
	point.respawn_now()
	assert_true(point.is_available())
	assert_true(point.is_in_group(GatherPoint.GROUP))
