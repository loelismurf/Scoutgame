# Ein Schritt eines Kurses (LessonData): eine Aufgabe, die man am Übungsposten löst.
class_name LessonStep
extends Resource

## CHOICE = eine von mehreren Antworten, ORDER = in die richtige Reihenfolge bringen, TEXT = ein Wort oder eine Zahl
## eintippen, MORSE = mit der Taste kurz und lang senden.
enum Kind { CHOICE, ORDER, TEXT, MORSE }

@export var kind: Kind = Kind.CHOICE
@export_multiline var prompt: String = ""
## Aufgabe in der Prüfung, ohne Hinweise zur Lösung. Leer = wie beim Üben.
@export_multiline var exam_prompt: String = ""
## CHOICE: die richtige Antwort zuerst. ORDER: in der richtigen Reihenfolge. Das Fenster mischt sie.
@export var options: Array[String] = []
## TEXT: die Lösung (Gross- und Kleinschreibung egal). MORSE: die Zeichen, Buchstaben mit Abstand («... --- ...»).
@export var answer: String = ""
## Morsezeichen, die man zu dieser Aufgabe empfängt (Knopf «Abspielen» mit Lampe und Ton). Leer = keine.
@export var received: String = ""
## Morsezeichen, die man sieht und übersetzt; beim Üben kann man sie anklicken. Leer = keine.
@export var shown: String = ""
## Zeichnung dazu, z. B. «semaphor:A» oder «weg:pfeil» (LessonPicture). Leer = keine.
@export var picture: String = ""
## Erscheint, wenn der Schritt gelöst ist. Fett geht mit [b]…[/b].
@export_multiline var explanation: String = ""


## Ist diese Antwort richtig? CHOICE: der Text, ORDER: die Texte mit «|» verbunden, sonst die Eingabe.
func is_right(given: String) -> bool:
	match kind:
		Kind.CHOICE:
			return not options.is_empty() and given == options[0]
		Kind.ORDER:
			return given == "|".join(options)
		Kind.MORSE:
			return given.replace(" ", "") == answer.replace(" ", "")
	return plain(given) == plain(answer)


## Die Morsezeichen, um die es geht: zu sendende, empfangene oder zu übersetzende. Leer = keine.
func morse_code() -> String:
	return answer if kind == Kind.MORSE else received + shown


## Die Antwort, wie is_right sie erwartet (für Tests).
func right_answer() -> String:
	match kind:
		Kind.CHOICE:
			return options[0]
		Kind.ORDER:
			return "|".join(options)
	return answer


# Ohne Leerzeichen, Gross-/Kleinschreibung und mit Punkt statt Komma: «1,5» und «1.5» gelten beide.
static func plain(text: String) -> String:
	return text.to_lower().replace(" ", "").replace(",", ".")
