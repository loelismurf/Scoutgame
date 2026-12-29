# Befehle im Chat: Eine Zeile, die mit «/» anfängt, geht an niemanden. Sie wird hier in eine Anfrage an den Server übersetzt.
# Neuer Befehl: Zeile in COMMANDS und Fall in run().
class_name ChatCommands
extends RefCounted

const SIGN: String = "/"
## Befehl → {words: was man tippen kann (das erste steht in der Hilfe), help: Erklärung}
const COMMANDS: Dictionary[StringName, Dictionary] = {
	&"home": {"words": ["haus", "heim", "home"], "help": "nach Hause («/haus 2»: zum zweiten Grundstück)"},
	&"village": {"words": ["lindwil", "lindenwald", "dorf"], "help": "auf den Dorfplatz von Lindwil"},
	&"visit": {"words": ["besuch", "besuche", "zu", "tp"], "argument": "Name", "help": "zu einem Mitspieler, wenn er zustimmt"},
	&"back": {"words": ["zurück", "zurueck", "back"], "help": "dorthin, wo du zuletzt heimgereist bist"},
	&"yes": {"words": ["ja"], "help": "eine Anfrage annehmen"},
	&"no": {"words": ["nein"], "help": "eine Anfrage ablehnen"},
	&"help": {"words": ["hilfe", "help", "?"], "help": "diese Liste"},
}


static func is_command(text: String) -> bool:
	return text.strip_edges().begins_with(SIGN)


## Führt eine Befehlszeile aus. Zurück kommt, was der Person gezeigt werden soll (leer = nichts).
static func run(text: String) -> PackedStringArray:
	var line: String = text.strip_edges().substr(SIGN.length())
	var word: String = line.get_slice(" ", 0).to_lower()
	var argument: String = line.substr(word.length()).strip_edges()
	match _id_of(word):
		&"home":
			Client.travel("home", argument)
		&"village":
			Client.travel("village")
		&"visit":
			if argument.is_empty():
				return [TranslationServer.translate("Schreib den Namen dazu, zum Beispiel: /besuch Fuchs")]
			Client.travel("visit", argument)
		&"back":
			Client.travel("back")
		&"yes":
			Client.answer_ask(true)
		&"no":
			Client.answer_ask(false)
		&"help":
			return help()
		_:
			return [TranslationServer.translate("Diesen Befehl gibt es nicht. /hilfe zeigt alle.")]
	return []


static func help() -> PackedStringArray:
	var lines: PackedStringArray = []
	for command: Dictionary in COMMANDS.values():
		var argument: String = " <%s>" % TranslationServer.translate(command["argument"]) if command.has("argument") else ""
		lines.append("%s%s%s: %s" % [SIGN, command["words"][0], argument, TranslationServer.translate(command["help"])])
	return lines


static func _id_of(word: String) -> StringName:
	for id: StringName in COMMANDS:
		if word in COMMANDS[id]["words"]:
			return id
	return &""
