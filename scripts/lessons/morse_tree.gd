# Der Morsebaum: wo auf der Karte (A6 quer, Masse in mm) welches Morsezeichen steht. Der Vorgänger eines Zeichens ist
# immer dasselbe ohne das letzte Signal: Zu «-.-.» (C) kommt man über «-», «-.» und «-.-».
# Daraus zeichnet tools/icons/build_morse_tree.gd die Karte und MorseCard den leuchtenden Weg.
class_name MorseTree
extends RefCounted

const PAGE := Vector2(148, 105)
const ROOT := Vector2(74, 9)
## Morsezeichen → [Text, Art, x, y]. Art: b = Buchstabe, z = Zahl, s = Satzzeichen, k = Kasten, p = Zwischenschritt.
const PLACES: Dictionary[String, Array] = {
	".": ["E", "b", 39.5, 14.5], "-": ["T", "b", 108.5, 14.5],
	"..": ["I", "b", 22.3, 24.5], ".-": ["A", "b", 56.8, 24.5], "-.": ["N", "b", 91.3, 24.5], "--": ["M", "b", 125.8, 24.5],
	"...": ["S", "b", 13.6, 35], "..-": ["U", "b", 30.9, 35], ".-.": ["R", "b", 48.1, 35], ".--": ["W", "b", 65.4, 35],
	"-..": ["D", "b", 82.6, 35], "-.-": ["K", "b", 99.9, 35], "--.": ["G", "b", 117.1, 35], "---": ["O", "b", 134.4, 35],
	"....": ["H", "b", 9.3, 46], "...-": ["V", "b", 17.9, 46], "..-.": ["F", "b", 26.6, 46], "..--": ["Ü", "b", 35.2, 46],
	".-..": ["L", "b", 43.8, 46], ".-.-": ["Ä", "b", 52.4, 46], ".--.": ["P", "b", 61.1, 46], ".---": ["J", "b", 69.7, 46],
	"-...": ["B", "b", 78.3, 46], "-..-": ["X", "b", 86.9, 46], "-.-.": ["C", "b", 95.6, 46], "-.--": ["Y", "b", 104.2, 46],
	"--..": ["Z", "b", 112.8, 46], "--.-": ["Q", "b", 121.4, 46], "---.": ["Ö", "b", 130.1, 46], "----": ["CH", "b", 138.7, 46],
	".....": ["5", "z", 7.0, 57], "....-": ["4", "z", 11.6, 57], "...--": ["3", "z", 22.2, 57], "..---": ["2", "z", 38.0, 57],
	".----": ["1", "z", 71.7, 57], "-....": ["6", "z", 76.3, 57], "--...": ["7", "z", 110.2, 57], "---..": ["8", "z", 127.6, 57],
	"----.": ["9", "z", 136.4, 57], "-----": ["0", "z", 141.0, 57],
	"...-.": ["Verstanden", "k", 19.4, 66], "..--.": ["", "p", 31.2, 66], "..--..": ["?", "s", 30.0, 76],
	".-...": ["Warten", "k", 42.6, 66], ".-...-": ["", "p", 42.6, 76], ".-...-.": ["Zeichengebung\nist schlecht", "k", 42.6, 86],
	".-...-..": ["Leuchtstärke", "k", 42.6, 95.5],
	".-.-.": ["+", "s", 51.4, 66], ".-.-.-": [".", "s", 48.6, 76],
	".--..": ["", "p", 61.4, 66], ".--...": ["Abbrechen", "k", 57.5, 76], ".--..-": ["", "p", 65.0, 76], ".--..-.": ["", "p", 65.0, 86],
	".--..-..": ["Leuchtschwierigkeiten", "k", 65.0, 95.5],
	".--.-": ["", "p", 65.8, 66], ".--.-.": ["@", "s", 69.0, 76], ".----.": ["'", "s", 71.7, 66],
	"......": ["", "p", 7.0, 66], ".......": ["", "p", 7.0, 76], "........": ["IRRTUM", "k", 9.6, 95.5],
	"....-.": ["", "p", 11.6, 66], "....-..": ["Signal\nlangsamer", "k", 16.0, 86],
	"-....-": ["-", "s", 76.3, 66], "-...-": ["=", "s", 81.2, 66], "-..-.": ["/", "s", 86.4, 66],
	"-.-.-": ["", "p", 96.6, 66], "-.-.-.": [";", "s", 96.0, 76], "-.--.": ["(", "s", 103.6, 66], "-.--.-": [")", "s", 104.6, 76],
	"--..-": ["", "p", 114.6, 66], "--..--": [",", "s", 115.6, 76], "---...": [":", "s", 127.2, 66]}
## Hier trifft die Linie den Kasten nicht in der Mitte: Zeichen → x.
const LINE_ENDS: Dictionary[String, float] = {"...-.": 17.4, "........": 7.0, "....-..": 11.6}
const RADIUS: Dictionary[String, float] = {"b": 2.9, "z": 2.0, "s": 2.0, "p": 1.0}


static func position_of(code: String) -> Vector2:
	return ROOT if code.is_empty() else Vector2(PLACES[code][2], PLACES[code][3])


## Die Signale des Buchstabens bis zu dieser Stelle: «.- ...» und 4 → «..».
static func path_at(code: String, index: int) -> String:
	return code.left(index + 1).get_slice(" ", code.left(index + 1).count(" "))


static func is_letter_end(code: String, index: int) -> bool:
	return index == code.length() - 1 or code[index + 1] == " "


## Wo die Linie zu diesem Zeichen endet (bei breiten Kästen nicht in der Mitte).
static func line_end(code: String) -> Vector2:
	var end: Vector2 = position_of(code)
	end.x = LINE_ENDS.get(code, end.x)
	return end


## Halbe Grösse des Zeichens auf der Karte in mm.
static func radius_of(code: String) -> float:
	return 1.3 if code.is_empty() else RADIUS.get(PLACES[code][1], 2.0)
