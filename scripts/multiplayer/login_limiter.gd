# Bremst das Durchprobieren von Passwörtern und Einladungscodes. Gezählt werden nur falsche Versuche: pro Adresse und Name, und
# mit einer höheren Grenze pro Adresse. Wer zu oft danebenliegt, wartet kurz; andere Leute merken davon nichts.
# Werte: data/balancing/network.tres.
class_name LoginLimiter
extends RefCounted

var _config: NetworkConfig
# Adresse oder «Adresse|Name» → Zeitpunkte der falschen Versuche (Sekunden)
var _failures: Dictionary[String, PackedFloat64Array] = {}


func _init(config: NetworkConfig) -> void:
	_config = config


## Darf von dieser Adresse aus noch jemand versuchen, sich mit diesem Namen anzumelden? now: Sekunden.
func may_try(address: String, name_key: String, now: float) -> bool:
	return _recent("%s|%s" % [address, name_key], now) < _config.failed_logins_per_name \
		and _recent(address, now) < _config.failed_logins_per_address


func add_failure(address: String, name_key: String, now: float) -> void:
	for key: String in ["%s|%s" % [address, name_key], address]:
		_recent(key, now)  # Altes wegräumen
		var times: PackedFloat64Array = _failures.get(key, PackedFloat64Array())
		times.append(now)
		_failures[key] = times


func _recent(key: String, now: float) -> int:
	if not _failures.has(key):
		return 0
	var recent := PackedFloat64Array()
	for time: float in _failures[key]:
		if now - time < _config.login_pause_seconds:
			recent.append(time)
	if recent.is_empty():
		_failures.erase(key)
	else:
		_failures[key] = recent
	return recent.size()
