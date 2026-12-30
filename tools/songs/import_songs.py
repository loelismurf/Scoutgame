# Bringt Lieder und Griffe ins Spiel: tools/songs/lieder/*.txt → data/songs/, tools/songs/griffe.txt → data/chords/.
# Aufruf im Projektordner:
#   python tools/songs/import_songs.py            alles schreiben
#   python tools/songs/import_songs.py --check    nur prüfen, nichts schreiben
#
# So sieht eine Liederdatei aus, und so kommen Scans ins Spiel: documentation/gameplay/lieder-importieren.md
#
# Geschrieben wird nur, wenn alle Dateien in Ordnung sind. Die Dateien in data/songs/ und data/chords/ nicht von Hand ändern:
# Der nächste Import überschreibt sie.
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SONGS_IN = ROOT / "tools/songs/lieder"
CHORDS_IN = ROOT / "tools/songs/griffe.txt"
SONGS_OUT = ROOT / "data/songs"
CHORDS_OUT = ROOT / "data/chords"

# Töne in Halbtönen ab C, deutsche Schreibweise (H und B).
TONES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 10, "H": 11}
TONE_IDS = ["c", "cis", "d", "es", "e", "f", "fis", "g", "as", "a", "b", "h"]
# Welche Töne zu einem Griff gehören, gezählt ab dem Grundton.
KINDS = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11),
         "sus4": (0, 5, 7), "sus2": (0, 2, 7), "6": (0, 4, 7, 9), "dim": (0, 3, 6), "aug": (0, 4, 8)}
# Leere Saiten der Gitarre, tief nach hoch (MIDI), und die vier Saiten des einfachen Modus (G2 D3 A3 E4).
GUITAR = [40, 45, 50, 55, 59, 64]
SIMPLE = [43, 50, 57, 64]
BOOKS = {"grundlieder": False, "rondo": True}
# Wer darf das Lied spielen? «buch» = nur Leute, die das gedruckte Rondo besitzen (Frage im Profil, E-161).
LICENSES = {"frei": False, "buch": True}
# Wo kann man das Lied spielen? «griffe» = nur mit Griffen, die Melodie spielt dort leise mit.
MODES = {"beide": False, "griffe": True}
KNOWN = {"id", "title", "description", "book", "page", "order", "tempo", "beats", "pattern", "xp", "source", "rights", "license", "modes", "melody", "names"}
STRUM = -1


class SongError(Exception):
    pass


def chord_key(name: str, english: bool = False) -> tuple[int, str]:
    """«F#m» → (6, "m"). Kleine Buchstaben sind Moll, wie in vielen Liederbüchern: «a» = Am. «G/H» wird zu G."""
    match = re.fullmatch(r"([A-Ha-h])(#|is|es|s|b)?(.*)", name.split("/")[0].strip())
    if match is None:
        raise SongError(f"Griff «{name}» ist nicht lesbar")
    letter, sign, kind = match.groups()
    if sign == "s" and letter.upper() not in "EA":   # nur Es und As, sonst gehört das s zu «sus4»
        sign, kind = None, "s" + kind
    if sign == "s" and kind.startswith("us"):        # Esus4, Asus4
        sign, kind = None, "s" + kind
    tone = TONES[letter.upper()]
    if english and letter.upper() == "B":
        tone = 11
    if not english and letter.upper() == "B" and sign == "b":  # «Bb» meint überall dasselbe wie das deutsche B
        sign = None
    tone += {"#": 1, "is": 1, "b": -1, "es": -1, "s": -1}.get(sign, 0)
    kind = kind.replace("min", "m") if kind.startswith("min") else kind
    if letter.islower() and not kind.startswith("m"):
        kind = "m" + kind
    if kind not in KINDS:
        raise SongError(f"Griffart «{kind}» in «{name}» kennt das Werkzeug nicht")
    return tone % 12, kind


def chord_id(key: tuple[int, str]) -> str:
    return TONE_IDS[key[0]] + ("_" + key[1] if key[1] else "")


def read_chords() -> dict:
    chords = {}
    for number, raw in enumerate(CHORDS_IN.read_text(encoding="utf-8").splitlines(), 1):
        words = raw.split()
        if not words or words[0] == "#":
            continue
        try:
            name, shape = words[0], words[1]
            signs = shape.split(",") if "," in shape else list(shape)
            frets = [-1 if sign == "x" else int(sign) for sign in signs]
            if len(frets) != 6:
                raise SongError(f"{len(frets)} Saiten statt 6")
            key = chord_key(name)
            tones = {(GUITAR[k] + fret) % 12 for k, fret in enumerate(frets) if fret >= 0}
            allowed = {(key[0] + step) % 12 for step in KINDS[key[1]]}
            if not tones <= allowed or key[0] not in tones:
                raise SongError(f"{shape} klingt nicht wie {name}")
            if key in chords:
                raise SongError(f"{name} steht doppelt da")
            chords[key] = {"id": chord_id(key), "name": name, "frets": frets, "order": len(chords) + 1}
        except (SongError, ValueError, IndexError) as error:
            raise SongError(f"griffe.txt, Zeile {number}: {error}") from error
    return chords


def midi(name: str) -> int:
    match = re.fullmatch(r"([A-H])(is|#)?(\d)", name)
    if match is None:
        raise SongError(f"Ton «{name}» ist nicht lesbar (Beispiel: G3, Fis3, H3:2)")
    letter, sharp, octave = match.groups()
    return 12 * (int(octave) + 1) + TONES[letter] + (1 if sharp else 0)


def read_melody(line: str) -> list:
    """«D3 G3:2 -» → Töne für den einfachen Modus: (Schlag, Saite, Halbtöne über der leeren Saite)."""
    beat, notes = 0.0, []
    for word in line.split():
        name, _, length = word.partition(":")
        if name != "-":
            pitch = midi(name)
            fitting = [k for k in range(4) if SIMPLE[k] <= pitch]
            if not fitting or pitch - SIMPLE[fitting[-1]] > 12:
                raise SongError(f"Ton {name} liegt ausserhalb von G2 bis E5")
            notes.append((beat, fitting[-1], pitch - SIMPLE[fitting[-1]]))
        beat += float(length or 1)
    return notes


def strokes_of(chord: dict, start: float, length: float, pattern: list, beats: int) -> list:
    """Anschläge, solange dieser Griff dauert. Das Muster füllt immer einen ganzen Takt."""
    step = beats / len(pattern)
    result = []
    index = round(start / step)
    while index * step < start + length - 0.001:
        sign = pattern[index % len(pattern)]
        if index * step >= start - 0.001 and sign != "-":
            if sign == "S":
                string = STRUM
            elif sign == "B":
                string = next(k for k, fret in enumerate(chord["frets"]) if fret >= 0)
            else:
                string = 6 - int(sign)                     # Gitarrensaite 1 = hohe e-Saite
                if chord["frets"][string] < 0:
                    raise SongError(f"Bei {chord['name']} klingt Saite {sign} nicht, anderes Zupfmuster nehmen")
            result.append((index * step, string))
        index += 1
    return result


def read_song(path: Path, chords: dict) -> dict:
    head, lines = {}, []
    for raw in path.read_text(encoding="utf-8-sig").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        entry = re.fullmatch(r"\{(\w+):\s*(.*)\}", line)
        if entry is None:
            lines.append(line)
        elif entry.group(1) not in KNOWN:
            raise SongError(f"Angabe «{entry.group(1)}» gibt es nicht. Möglich: {', '.join(sorted(KNOWN))}")
        else:
            head[entry.group(1)] = entry.group(2).strip()
    for needed in ("id", "title", "tempo", "source", "rights"):
        if not head.get(needed):
            raise SongError(f"{{{needed}: …}} fehlt")
    if head["id"] != path.stem or not re.fullmatch(r"[a-z0-9_]+", head["id"]):
        raise SongError("id und Dateiname müssen gleich sein (kleine Buchstaben, Ziffern, _)")
    if head.get("book", "rondo") not in BOOKS:
        raise SongError("book ist grundlieder oder rondo")
    in_songbook = BOOKS[head.get("book", "rondo")]
    if in_songbook and "license" not in head:  # bewusst Pflicht: So bleibt kein geschütztes Lied aus Versehen offen
        raise SongError("{license: …} fehlt: buch (nur mit gedrucktem Rondo) oder frei")
    if head.get("license", "frei") not in LICENSES:
        raise SongError("license ist buch oder frei")
    if not in_songbook and LICENSES[head.get("license", "frei")]:
        raise SongError("Grundlieder braucht die Geschichte, sie müssen für alle frei sein")
    if head.get("modes", "beide") not in MODES:
        raise SongError("modes ist beide oder griffe")
    if not in_songbook and MODES[head.get("modes", "beide")]:
        raise SongError("Grundlieder muss man einfach spielen können")
    beats = int(head.get("beats", 4))
    pattern = head.get("pattern", "S " * beats).split()
    if not pattern or any(sign not in ("S", "B", "-", "1", "2", "3", "4", "5", "6") for sign in pattern):
        raise SongError("pattern: nur S (alle Saiten), B (Bass), 1–6 (eine Saite) und - (Pause)")
    song = {"head": head, "beats": beats, "notes": read_melody(head.get("melody", "")), "strokes": [], "chords": [], "lyrics": []}
    beat = 0.0
    for line in lines:
        parts = re.split(r"\[([^\]]+)\]", line)
        if parts[0].strip():
            raise SongError(f"Die Zeile «{line}» muss mit einem Griff in eckigen Klammern beginnen")
        text = "".join(parts[0::2]).strip()
        if text:
            song["lyrics"].append((beat, re.sub(r"\s+", " ", text)))
        for name in parts[1::2]:
            name, _, length = name.partition(":")
            key = chord_key(name, head.get("names") == "englisch")
            if key not in chords:
                raise SongError(f"Griff «{name}» fehlt in tools/songs/griffe.txt")
            seconds = float(length or beats)
            song["chords"].append((beat, chords[key]["id"]))
            song["strokes"] += strokes_of(chords[key], beat, seconds, pattern, beats)
            beat += seconds
    if not song["strokes"] and MODES[head.get("modes", "beide")]:
        raise SongError("modes: griffe, aber es stehen keine Griffe da")
    if not song["strokes"] and not song["notes"]:
        raise SongError("weder Griffe noch Melodie gefunden")
    return song


def quoted(text: str) -> str:
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        file.write(text)


def chord_text(chord: dict) -> str:
    return ('[gd_resource type="Resource" script_class="ChordData" format=3]\n\n'
            '[ext_resource type="Script" path="res://scripts/data_types/chord_data.gd" id="1_chord"]\n\n'
            '[resource]\nscript = ExtResource("1_chord")\n'
            f'id = "{chord["id"]}"\nchord_name = {quoted(chord["name"])}\norder = {chord["order"]}\n'
            f'frets = PackedInt32Array({", ".join(map(str, chord["frets"]))})\n')


def song_text(song: dict) -> str:
    head = song["head"]
    in_songbook = BOOKS[head.get("book", "rondo")]
    page = int(head.get("page", 0))
    lines = ['[gd_resource type="Resource" script_class="SongData" format=3]\n',
             '[ext_resource type="Script" path="res://scripts/data_types/song_data.gd" id="1_song"]\n',
             "[resource]", 'script = ExtResource("1_song")', f'id = "{head["id"]}"', f'display_name = {quoted(head["title"])}',
             f'description = {quoted(head.get("description", ""))}', f'order = {int(head.get("order", 100 + page))}', f'tempo = {int(head["tempo"])}']
    if song["notes"]:
        lines.append("notes = PackedVector3Array(%s)" % ", ".join("%g, %d, %d" % note for note in song["notes"]))
    lines.append(f'reward_xp = {int(head.get("xp", 20))}')
    if in_songbook:
        lines += ["in_songbook = true", f"page = {page}"]
        if LICENSES[head["license"]]:
            lines.append("needs_printed_book = true")
        if MODES[head.get("modes", "beide")]:
            lines.append("chords_only = true")
    if song["strokes"]:
        lines += ["strokes = PackedVector2Array(%s)" % ", ".join("%g, %d" % stroke for stroke in song["strokes"]),
                  "chord_ids = PackedStringArray(%s)" % ", ".join(f'"{entry[1]}"' for entry in song["chords"]),
                  "chord_beats = PackedFloat32Array(%s)" % ", ".join("%g" % entry[0] for entry in song["chords"])]
    if song["lyrics"]:
        lines += ["lyrics = PackedStringArray(%s)" % ", ".join(quoted(entry[1]) for entry in song["lyrics"]),
                  "lyric_beats = PackedFloat32Array(%s)" % ", ".join("%g" % entry[0] for entry in song["lyrics"])]
    lines += [f'source = {quoted(head["source"])}', f'rights = {quoted(head["rights"])}']
    return "\n".join(lines) + "\n"


def main() -> int:
    only_check = "--check" in sys.argv
    sys.stdout.reconfigure(encoding="utf-8")  # sonst zeigt die Windows-Konsole Umlaute falsch
    problems, songs = [], []
    try:
        chords = read_chords()
    except SongError as error:
        print("FEHLER", error)
        return 1
    for path in sorted(SONGS_IN.glob("*.txt")):
        try:
            songs.append(read_song(path, chords))
        except (SongError, ValueError) as error:
            problems.append(f"{path.name}: {error}")
    if problems:
        print("\n".join("FEHLER " + text for text in problems))
        print("Nichts geschrieben.")
        return 1
    for song in songs:
        head = song["head"]
        print(f'{head["title"]}: {len(song["notes"])} Töne, {len(song["strokes"])} Anschläge, {len({entry[1] for entry in song["chords"]})} Griffe')
        if LICENSES[head.get("license", "frei")]:
            print("  nur mit gedrucktem Rondo")
        if head["rights"].lower() in ("offen", "unbekannt"):
            print("  HINWEIS Rechte noch offen: vor einer Veröffentlichung klären")
    if only_check:
        return 0
    for chord in chords.values():
        write(CHORDS_OUT / f'{chord["id"]}.tres', chord_text(chord))
    for song in songs:
        write(SONGS_OUT / f'{song["head"]["id"]}.tres', song_text(song))
    for path in sorted(SONGS_OUT.glob("*.tres")):
        if path.stem not in {song["head"]["id"] for song in songs}:
            print(f"HINWEIS {path.name} hat keine Liederdatei mehr. Von Hand löschen, falls das Lied weg soll.")
    print(f"Fertig: {len(songs)} Lieder, {len(chords)} Griffe")
    return 0


if __name__ == "__main__":
    sys.exit(main())
