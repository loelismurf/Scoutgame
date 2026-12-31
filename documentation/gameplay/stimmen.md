# Stimmen

Die Figuren sprechen ihre Dialoge, und eine Erzählstimme liest Zwischenszenen, Kapitel und die endlose Geschichte vor (E-171). Vorerst nur auf Deutsch.
Jede Figur hat eine eigene Stimme, auch die Dorfleute und die zwölf Wandernden der endlosen Geschichte.

Im Spiel: Fenster «Ton», Regler **Stimmen** (0 = niemand spricht). Im Dialogfenster spielt **Nochmals anhören** den Text noch einmal ab.

## Neue Figur oder neuer Text

```powershell
python tools/voices/make_voices.py
```

Mehr braucht es nicht. Das Skript findet selbst, was neu ist:

- **Neue Figur:** Sie bekommt eine Stimme, die zu Alter und Geschlecht ihres Modells passt und den anderen möglichst wenig gleicht. Der Eintrag steht danach in
  `data/voices/voices.json`.
- **Neuer oder geänderter Text:** Nur dieser Satz wird gesprochen. Aufnahmen ohne Text werden gelöscht.

Vergisst man es, schlägt `tests/unit/test_voices.gd` fehl und nennt die fehlenden Sätze. Im Spiel bleibt es dort still, sonst passiert nichts.

Auffällige Sätze (zu schnell, lange Pause, abgeschnittenes Ende, andere Stimme) spricht das Skript bis zu dreimal. Hilft das nicht, steht am Schluss «Bitte anhören».
Passt die Tonlage einer neuen Stimme nicht zu `type`, entwirft es weitere Vorschläge.

`--check` zeigt nur, was fehlt. `--only npc_luca` spricht nur diese Stimme. Braucht gerade ein Spiel die Grafikkarte, wartet das Skript. Abbrechen darf man jederzeit,
der nächste Lauf macht weiter.

## Ändern

| Ich möchte … | Wo |
|---|---|
| eine andere Stimme für eine Figur | `data/voices/voices.json`: `description` ändern (Englisch versteht das Modell am besten), Skript laufen lassen |
| dass ein Wort überall anders ausgesprochen wird | `data/voices/pronunciation.json`, siehe [Schweizer Wörter](#schweizer-wörter). Danach das Skript laufen lassen, es spricht alle Sätze mit diesem Wort neu |
| dass ein Satz anders gesprochen wird, als er geschrieben ist | `data/voices/spoken_texts.json`: angezeigter Absatz → gesprochener Text |
| Pausen, Reichweite, Figur für die Hörprobe | `data/balancing/voices.tres` |
| einen misslungenen Satz neu | die `.ogg`-Datei in `assets/audio/voices/de/<figur>/` löschen, Skript laufen lassen |
| eine echte Aufnahme verwenden | die `.ogg`-Datei durch die eigene mit gleichem Namen ersetzen |

`type` in `voices.json` (`mann`, `frau`, `jugend_m`, `jugend_w`, `kind`) sagt dem Skript, welche Tonhöhe zu erwarten ist.

## Schweizer Wörter

Das Sprachmodell liest «Grüezi» hochdeutsch und versteht keine Lautschrift. In `data/voices/pronunciation.json` steht darum pro Wort, wie es klingen soll:

| Eintrag | Bedeutung |
|---|---|
| `spellings` | Schreibweisen, die das Modell richtig liest («Grützi»). Angezeigt wird im Spiel weiterhin das richtige Wort. Für einfache Fälle genügt das |
| `examples` | vorgesprochene Sätze: Datei, Text und wo das Wort steht (`from`, `to` in Sekunden) |
| `sounds` | Laute, die im Wort vorkommen müssen (Suchmuster in Lautschrift), damit ein Versuch als richtig gilt |

Aus einem vorgesprochenen Satz übernimmt das Modell nur die Aussprache, die Stimme bleibt die der Figur. Auch eine sehr tiefe Stimme darf also einem Kind vorsprechen.
Das gelingt nicht jedes Mal. Darum spricht das Skript solche Sätze bis zu 48-mal, vergleicht jeden Versuch mit dem Vorgesprochenen und behält den besten. Sagt eine Figur ein
Wort schon richtig, dient diese Aufnahme als Vorlage für ihre weiteren Sätze. Neue Figuren, die «Grüezi» sagen, sprechen es so von selbst richtig aus.

**Neues Wort vorsprechen:** Satz als WAV aufnehmen, nach `D:\scoutgame-stimmen\vorsprechen` legen, Eintrag nach dem Muster der anderen ergänzen, Skript laufen lassen. Die Aufnahmen
bleiben auf dem Computer und gehören nicht ins Projekt. Fehlen sie, nimmt das Skript nur die erste Schreibweise.

## Wechselnde Teile

Dorfnamen, Tasten, Orte und dein Pfadiname stehen erst im Spiel fest. Die Stimme sagt dort etwas Allgemeines: Angezeigt wird «Grüezi in Hinternusswil!», gesprochen «Grüezi!».
Namen von Figuren und Fundstücke der endlosen Geschichte werden einzeln gesprochen. Sätze, die der Server aus Zahlen zusammensetzt («Hast du schon 3 × Holz für mich?»),
haben pro Figur eine allgemeine Fassung. Hinweise in Klammern, Listen und die Zettel am Gute-Tat-Brett spricht niemand.

## Aufbau

| Teil | Datei |
|---|---|
| Abspielen (Autoload `Voices`) | `scripts/audio/voices.gd` |
| Welche Datei gehört zu welchem Absatz? (vom Skript geschrieben) | `data/voices/index.json` |
| Alle gesprochenen Sätze sammeln | `tools/voices/voice_lines.gd` |
| Stimmen entwerfen, sprechen, messen | `tools/voices/make_voices.py` |
| Schweizer Wörter: Vorgesprochenes und Lautprüfung | `tools/voices/pronunciation.py` |
| Vorlage jeder Stimme | `tools/voices/reference/` |
| Tests | `tests/unit/test_voices.gd`, `tests/integration/test_voice_playback.gd` |

Das Spiel sucht jeden Absatz im Verzeichnis: zuerst bei der Figur, dann bei der Erzählstimme. Der Server weiss nichts davon, und die reine Server-exe enthält keine Aufnahmen.
Dauert ein Satz in einer Zwischenszene länger als das Bild, wartet das Bild.

## Einrichten auf einem neuen Computer

Nur nötig, um Stimmen zu erzeugen. Zum Spielen braucht es nichts. Voraussetzung: Nvidia-Grafikkarte mit 12 GB, rund 15 GB Platz. Der Ordner darf anders heissen, dann die
Umgebungsvariable `SCOUTGAME_VOICES` setzen.

1. In `D:\scoutgame-stimmen` ein Python 3.12 als `venv` anlegen.
2. Darin `torch` und `torchaudio` von `https://download.pytorch.org/whl/cu126` installieren, danach `qwen-tts`.
3. Von huggingface.co die Modelle `Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign` und `Qwen/Qwen3-TTS-12Hz-1.7B-Base` nach `modelle\Qwen3-TTS-VoiceDesign` und
   `modelle\Qwen3-TTS-Base` laden, dazu die Lauterkennung `facebook/wav2vec2-xlsr-53-espeak-cv-ft` nach `modelle\Lauterkennung`.

Danach läuft alles ohne Internet, es wird nichts hochgeladen.

## Weitere Sprachen

Das Modell spricht laut Anbieter auch Französisch, Italienisch und Englisch. Zuerst braucht es aber die übersetzten Texte ([Übersetzungen](../architecture/uebersetzungen.md)).
Die Aufnahmen liegen darum schon in einem Ordner pro Sprache (`de`).
