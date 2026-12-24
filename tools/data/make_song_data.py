# Schreibt die Lieder für die Lagerfeuer-Gitarre nach data/songs/. Alle Melodien sind für dieses Spiel erfunden.
# Eine Zeile ist eine Melodie aus «Ton:Länge» (Länge in Schlägen, ohne Angabe 1), «-» ist eine Pause.
# Das Skript sucht zu jedem Ton die passende Saite (G2 D3 A3 E4) und die Halbtöne darüber.
#
# Ausführen: python tools/data/make_song_data.py
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "songs")
STRINGS = [43, 50, 57, 64]
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "Fis": 6, "G": 7, "A": 9, "B": 10, "H": 11}

SONGS = [
    ("funken", "Funken", "Vier leere Saiten, zum Warmwerden.", 72, 12,
     "G2 D3 A3 E4 A3 D3 G2:2 G2 D3 A3 E4 E4 A3 G2:2"),
    ("tannbach", "Am Tannbach", "Ruhig wie das Wasser unter dem Steg.", 84, 14,
     "D3 G3 A3 H3:2 A3 G3 D3:2 G3 A3 H3 D4:2 H3 A3 G3:2 E3 G3 A3 H3 A3 G3 E3 D3:3"),
    ("morgentau", "Morgentau", "Für alle, die vor dem Wecker wach sind.", 96, 15,
     "G3 H3 D4 H3 G4:2 D4:2 C4 A3 D4 A3 H3:2 G3:2 G3 H3 D4 E4 D4:2 H3:2 A3 H3 A3 D3 G3:3"),
    ("sieben_wege", "Sieben Wege", "Ein Wanderlied, das im Kopf bleibt.", 112, 18,
     "D3 D3 G3 A3 H3 H3 A3:2 G3 G3 A3 H3 D4 D4 H3:2 E4 E4 D4 H3 A3 H3 G3:2 A3 H3 A3 G3 E3 D3 G3:3"),
    ("sternenlager", "Sternenlager", "Das Lied für die letzte Nacht im Lager.", 92, 20,
     "G3 A3 H3:2 D4 H3 A3:2 G3 A3 H3 D4 E4:3 - D4 E4 G4:2 E4 D4 H3:2 A3 H3 D4 H3 A3:3 - G3 A3 H3:2 D4 H3 A3:2 G3 E3 D3 E3 G3:4"),
]


def midi(name: str) -> int:
    return 12 * (int(name[-1]) + 1) + NAMES[name[:-1]]


def main() -> None:
    os.makedirs(ROOT, exist_ok=True)
    for order, (song_id, title, text, tempo, xp, line) in enumerate(SONGS, 1):
        beat, notes = 0.0, []
        for word in line.split():
            name, _, length = word.partition(":")
            if name != "-":
                pitch = midi(name)
                string = max(k for k in range(4) if STRINGS[k] <= pitch)
                notes.append((beat, string, pitch - STRINGS[string]))
            beat += float(length or 1)
        numbers = ", ".join("%g, %d, %d" % note for note in notes)
        with open(os.path.join(ROOT, song_id + ".tres"), "w", encoding="utf-8", newline="\n") as file:
            file.write('[gd_resource type="Resource" script_class="SongData" format=3]\n\n'
                       '[ext_resource type="Script" path="res://scripts/data_types/song_data.gd" id="1_song"]\n\n'
                       '[resource]\nscript = ExtResource("1_song")\n'
                       f'id = "{song_id}"\ndisplay_name = "{title}"\ndescription = "{text}"\norder = {order}\ntempo = {tempo}\n'
                       f'notes = PackedVector3Array({numbers})\nreward_xp = {xp}\n')
        print(song_id, len(notes), "Töne")


main()
