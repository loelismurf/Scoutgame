# Aussehen der Spielfigur

Bei einem neuen Konto und vor dem ersten Sologame führt «Gestalte deine Figur» durch die Wahl. Später öffnet «Aussehen» im Profil des Servers und im
Pausenmenü das Fenster mit der Vorschau. Wählbar sind 3 Geschlechter, 3 Staturen, 10 Gesichter, 6 Augenfarben, 7 Hauttöne, 32 Frisuren in
10 Farben und 52 Kleidungsstücke auf 10 Plätzen. Alles ist kosmetisch, Kleider geben keinen Vorteil.

![Aussehen](../grafik/figuren_ergebnis/aussehen.jpg)

![Uniformen der Stufen](../grafik/figuren_ergebnis/uniformen.jpg)

## Uniform der Stufe (E-086)

| Uniform | Hemd | Besatz | Extra |
|---|---|---|---|
| Wolfstufe | türkisblau | dunkelblau | – |
| Pfadistufe | beige | braun | – |
| Piostufe, beige | beige | braun (gleich wie Pfadistufe) | – |
| Piostufe, rot | rot | creme | dunkle Passe, Ärmelstreifen, Schulterschnur |
| Roverstufe | grün | dunkelgrün | – |

- Die Farben gelten für beide Pfadihemden (`is_uniform` in der Kleider-Datei). Besatz heisst: Schulterklappen, Taschenklappen, Bund,
  Saum und Namensstreifen.
- **Die Uniform gehört zur Stufe (E-175).** Alle beginnen in der Wolfstufe. Wer aufsteigt, trägt von selbst die nächste Uniform. Wählen kann man nur, wo eine
  Stufe zwei hat (Pios). Der Server prüft es (`PlayerState.fit_look`).
- **Farben ändern:** `data/looks/uniforms/*.tres` (`shirt_color`, `trim_color`, `pattern_color`), ohne Code und ohne Blender.
- **Neue Uniform:** eine Datei kopieren, neue `id`, `display_name` und `order` setzen. Sie erscheint von selbst in der Auswahl.
- **So funktioniert es:** Die Textur zeigt ein beiges Hemd. `player_uniform.gdshader` rechnet aus, wie viel heller oder dunkler jede Stelle
  ist als der Stoff, und wendet das auf die neue Farbe an. Falten und Nähte bleiben dadurch erhalten. Die Maske
  `player_uniform_mask.png` sagt, wo Stoff, Besatz und Muster liegen.

## Abzeichen am Ärmel (E-137)

Der linke Ärmel ist am Anfang leer. Wer alle Aufgaben einer [Etappe](abzeichen.md) erledigt hat, trägt ihr Abzeichen sofort und von selbst.

- Gezeigt wird die **höchste verdiente Etappe der eigenen Stufe**: als Wolf z. B. der Sternwolf, als Pfadi die 1., 2. oder 3. Etappe. Die nächste Etappe ersetzt die vorherige. Ohne Pfadihemd sieht man kein Abzeichen.
- **So funktioniert es:** `PlayerState.get_step_badge` sucht in den verdienten Abzeichen, `PlayerState.fit_look` setzt das Ergebnis ins Aussehen
  (`CharacterLook.step_badge`). Das macht der Server, darum kann sich niemand ein Abzeichen selbst anziehen. Verdient jemand eine Etappe, schickt
  `PlayerSync` das neue Aussehen allen Mitspielern.
- **Ändern:** Welche Aufgaben es braucht, steht in den Dateien der Etappen, siehe [Werte und Texte ändern](abzeichen.md#werte-und-texte-ändern).
- Die Vorschau im Profil eines Servers zeigt das Abzeichen auch. Beim Gestalten einer neuen Figur gibt es noch keines.

![Ohne Etappe, 1. bis 3. Etappe der Pfadistufe, Sternwolf](../grafik/figuren_ergebnis/etappen.jpg)

## Körper, Gesicht und Oberflächen (E-115)

| Teil | Was man sieht | Wo ändern |
|---|---|---|
| Körper, Gesichter | realistische Menschen, Alter, Statur und Gesichtsform | `tools/blender/humans/people.py` (`PLAYER`, `FACES`), dann `build_bodies.py` |
| Haut | Poren, Falten, durchscheinendes Licht | `human_skin.gdshader`, Werte in `models/human_skin.tres` |
| Augen, Brauen, Wimpern | feuchtes Auge mit Iris, Brauenhaare in der Haarfarbe | `human_eyes.gdshader`, `human_brows.gdshader` |
| Haare | 8 Frisuren aus Fotovorlagen (E-116), 24 aus Strähnen (E-113); darüber liegen bei allen einzelne Haare (E-151) | `PHOTO_HAIR` in `make_player.py`, `human_hair.gdshader`; `player_hair.py`, `player_hair.gdshader`; einzelne Haare: `human_strands.py`, `human_strands.gdshader` |
| Kleider | Webmuster, Maschen, Falten, Knöpfe, Kragen, gerolltes Halstuch mit Freundschaftsknoten (E-090) | `player_clothes.py`, `scarf_knot.py`, `player_clothes.gdshader` |

**So funktioniert es:** Kleider und Strähnen-Frisuren sind weiterhin für einen einfachen Schnitt-Körper gezeichnet (`player_kit.py`). `human.py` misst an
Schnitt und Mensch dieselben Stellen (Knie, Schritt, Schulter, Kinn, Augen, Scheitel), zieht jedes Stück dazwischen passend und schiebt es vor
die Haut. Darum passt jedes Kleidungsstück auf jeden Menschen. Das Hautbild speichert nur das Verhältnis zum mittleren Hautton, darum passt
jedes Gesicht zu jeder Hautfarbe.

**Gesichter:** `options.tres` hat pro Gesicht drei Angaben: `face_icons` (Bild), `face_skins` (Haut) und `face_brows` (Brauen). Die Form ist die
Verformung `face_1` bis `face_10` im Modell. Gespeicherte Aussehen behalten ihre Nummer, das Gesicht dazu ist aber neu.

## Geschlecht und Körper (E-147, E-175)

Wählbar sind Männlich, Weiblich und Divers. Kleider, Frisuren und Gesichter stehen allen offen.

- **In der Wolfstufe sehen alle gleich aus**, also auch beim Gestalten einer neuen Figur. Ab der Pfadistufe wächst die Figur ein wenig mit: etwas breitere oder
  schmalere Schultern, bei Weiblich ein angedeuteter Umriss unter dem Hemd.
- **Nur die Kleider haben diese Form.** Die Figur ist immer angezogen: Oberteil und Hose oder Rock lassen sich wechseln, aber nie ausziehen. Nackte Haut unter den
  Kleidern und Geschlechtsmerkmale gibt es im Modell nicht.
- **Werte** in `options.tres`: `stage_growth` (wie viel man je Stufe sieht, 0 bis 1), `gender_builds` (Schultern) und `gender_curves` (Umriss) je Geschlecht.
  Mit 0 bei `gender_curves` gibt es den Umriss nirgends. Ansehen: `--only=stufen` im Fotostudio.

## Hosen, Röcke, Gürtel und Brillen (E-148)

- **14 Hosen und Röcke**, jede in 15 Stofffarben oder so, wie sie gemalt ist. Die Farben stehen in `cloth_colors` (`options.tres`). Falten und Nähte bleiben
  beim Färben erhalten: Der Shader rechnet mit der mittleren Helligkeit des Stoffs (`dye_tone`, gemessen mit `tools/looks/measure_dye_tones.gd`).
- **7 Brillen** mit 11 Glasfarben, seit E-175 mit dünnem Gestell, Nasenpads, Scharnieren und Bügeln, die hinter dem Ohr abbiegen (`player_glasses.py`) (`lens_colors`). Das Glas färbt, was dahinter liegt. Mindestens 22 % des Lichts kommen durch (`clearest` in
  `player_lens.gdshader`), darum sieht man die Augen immer.
- **Gürtel** mit Lilie oder Kleeblatt, beide selbst gezeichnet. Sie laufen durch die Ösen am Hosenbund (E-175): Jede Hose mit Ösen hat im Modell ein eigenes Netz
  dafür (`waistband` in der Kleider-Datei, gebaut in `player_belt.py`). Ohne `waistband` gibt es keinen Gürtel, zum Beispiel bei der Trainerhose. Unter langen
  Jacken und der Schürze sieht man ihn nicht (`covers_belt`).
- **Röcke bewegen sich:** `ClothSway` (`scripts/player/cloth_sway.gd`) lässt den Saum im Wind schwingen, beim Losgehen zurückbleiben und beim Anhalten
  nachschwingen. Wind, Trägheit und grösster Ausschlag stehen in `data/balancing/cloth_sway.tres`.
- **Röcke liegen auf den Beinen:** Der Stoff hängt im Modell nur an der Hüfte (`hang_free` in `human.py`). `ClothDrape` meldet dem Shader, wo die Beine
  sind. `player_clothes.gdshader` legt den Stoff vorn über das vordere, hinten über das hintere Bein und schiebt ihn heraus, wo ein Bein durchkäme.
  Wie dick die Beine dafür gelten, steht als `leg_thickness` in `cloth_sway.tres`.
- **Unter jedem Rock** sitzt eine kurze dunkle Radlerhose (`Skirt_Shorts`). Sie gehört zum Rock und lässt sich nicht ausziehen.
  Das Spiel zeichnet sie etwas weiter hinten (`shorts_behind` in `cloth_sway.tres`), damit sie nie durch den Rock sticht.
- **Ansehen:** `--only=rock` im Studio zeigt alle Röcke im Stehen, Gehen, Rennen, Anhalten, Sitzen, Knien und Reiten (`rock,sitzen` nur die letzten
  drei, `rock,kraeftig` mit kräftiger Statur), `--only=kragen` Hals und Schultern aller Oberteile.

![Frisuren und Kleider](../grafik/figuren_ergebnis/frisuren_und_kleider.jpg)

## Pfadikrawatte und ihr Name (E-149)

Beim Gestalten der Figur trägt man immer eine Pfadikrawatte und wählt, wie man dazu sagt: **Team Foulard, Team Krawatte oder Team Schleifchen**. Danach
steht dieses Wort überall im Spiel, mit dem passenden Artikel. Die Wahl gilt für diesen Rechner und lässt sich unter «Aussehen → Hals» ändern.

- **So funktioniert es:** `TieWords` legt für alle Texte mit dem Wort eine eigene Übersetzung über die normale. Die drei Fassungen stehen in
  `localization/tie_words.json`. `extract_texts.py` schreibt sie nach den Regeln in `tools/i18n/tie_rules.json`.
- **Neuer Text mit «Krawatte»:** `python tools/i18n/extract_texts.py` ausführen. Stimmt ein Artikel nicht, eine Regel ergänzen. Ein Test meldet vergessene Texte.
- Das Muster gestaltet die Abteilung im [Krawatteneditor](abteilungen.md#krawatteneditor-e-150).

## Gestalte deine Figur

Die Schritte: Name, Um den Hals, Körper, Gesicht, Haare, Kleider, Liederbuch. Auf einem Server fällt der Name weg, er steht schon im Konto. Der Dialog kommt nach
dem Anlegen eines Kontos und vor einem neuen Sologame. «Zufällig» würfelt Körper, Gesicht und Haare aus. Gespeichert wird erst mit
«Fertig», «Schliessen» bricht ab. Beim Start über die Kommandozeile (`--solo`) kommt der Dialog nicht.

**Zoomen (E-175):** Mausrad oder zwei Finger auf der Vorschau, hier und im Fenster «Aussehen». Ziehen dreht die Figur.

Zum Testen nochmals zeigen: mit `--profile=neu` starten oder in `user://profile.json` den Eintrag `look` löschen.
Der letzte Schritt fragt nach dem gedruckten Liederbuch «Rondo» (E-161). Ohne Antwort bleibt «Fertig» gesperrt; wer schon eine Figur hat, wird beim nächsten Start einmal gefragt.

## Aufbau

| Datei | Aufgabe |
|---|---|
| `data/looks/options.tres` (`LookOptions`) | Staturen, Gesichter, Hauttöne, Frisuren, Haarfarben, Plätze für Kleider |
| `data/looks/garments/*.tres` (`GarmentData`) | Ein Kleidungsstück: Platz, Name, Bild, was es verdeckt |
| `data/looks/uniforms/*.tres` (`UniformData`) | Farben und Zusätze der Stufen |
| `data/looks/default_look.tres` (`CharacterLook`) | So sieht eine neue Figur aus |
| `scripts/data_types/character_look.gd` | Gewähltes Aussehen; `from_dict` prüft fremde und alte Werte |
| `scripts/player/player_visual.gd` | Zeigt am Modell die passenden Teile und färbt Haut und Haare |
| `scripts/player/cloth_sway.gd` | Schwung der Röcke, Werte in `data/balancing/cloth_sway.tres` |
| `scripts/ui/tie_words.gd` | Foulard, Krawatte oder Schleifchen in allen Texten |
| `scripts/ui/look_panel.gd` | Fenster «Aussehen» |
| `scripts/ui/character_creator.gd` | «Gestalte deine Figur», baut auf dem Fenster «Aussehen» auf |

**So funktioniert es:** `player.glb` enthält alle Kleider und Frisuren als eigene Netze am selben Skelett. `PlayerVisual`
schaltet nur die getragenen sichtbar und gibt die übrigen ab (`mesh = null`): Sonst belegte jede Person 18 statt 2 MB auf der Grafikkarte. Lange Ärmel und Hosen blenden Arme und Beine aus, damit keine Haut durch den Stoff
schaut. Verformungen (Blend Shapes) passen die Teile an: `sturdy` (Statur), `broad` (Schultern), `face_1` bis `face_10` (Gesicht), `under_hat` (Haare liegen unter dem Hut
flach), `in_boots` (Hosenbeine stecken im Stiefel), dazu `lap_left`/`lap_right` und `knee_left`/`knee_right` für Rock und Schürze.

**Rock und Schürze** fallen im Stehen als Glocke. Beugt sich ein Bein (sitzen, knien, reiten, paddeln, rennen), legt sich der Stoff
auf dieser Seite an den Oberschenkel, und was über das Knie reicht, hängt rund um das Schienbein herunter: vorn vor der Kniescheibe, hinten hinter der Wade. `ClothDrape` (`scripts/player/cloth_drape.gd`) liest dazu
nach jeder Bewegung die Haltung der Beine; darum gilt es auch für neue Bewegungen. Ab welcher Beugung das geschieht, steht dort in
`LAP_FROM` und `LAP_FULL`; Abstand zum Bein und Rundung am Knie stehen in `tools/blender/lib/human.py` (`LAP_FRONT`, `LAP_SIDE`,
`KNEECAP`, danach `python tools/blender/build_models.py player --import`).

**Speichern und Mehrspieler (E-175):** Auf einem Server gehört das Aussehen zum [Konto](../multiplayer/netzwerk.md#anmelden-mit-konto-e-175) und ist auf jedem Gerät
dasselbe. Der Server prüft es und schickt es allen weiter. Das Aussehen im Sologame liegt auf dem Gerät (`user://profile.json`).

## Kleiderschrank und Laden (E-073)

31 Stücke gehören allen von Anfang an, auch die ganze Pfadikleidung und alle Stücke aus E-148. 18 kauft man für 60 bis 300 Batzen, 3 gibt es als Belohnung:

| Stück | Woher |
|---|---|
| Geflochtenes Armband, Lager-T-Shirt | Ende von Kapitel 4 und Kapitel 7 |
| Bäckerschürze | eine Schicht in der Bäckerei |
| alle anderen mit Preis | Dorfladen, Dorfmarkt, Hofladen und Alpladen, je eigene Auswahl |

- Im Laden steht jedes Stück mit Bild und Preis; gekaufte kann man dort gleich anziehen. Im Fenster «Aussehen» steht bei fehlenden Stücken, woher man sie bekommt.
- Was jemand besitzt, steht im Spielstand (`PlayerState.wardrobe`, Regeln in `scripts/player/wardrobe.gd`). Der Server prüft Kauf und Anziehen.
  Was man nicht besitzt, zeigt er den anderen nicht.
- Werte: `price` und `unlock_hint` in `data/looks/garments/`, Angebot in `data/shops/` (`garments_for_sale`), Belohnung in der Quest-Datei
  (`reward_garments`). Ein Test prüft, dass jedes Stück irgendwo zu bekommen ist.

## Etwas ändern

- **Farbe, Name oder Reihenfolge:** direkt in den Dateien unter `data/looks/`. Listen in `options.tres` nur hinten
  verlängern, denn gespeicherte Aussehen merken sich die Nummer.
- **Neues Kleidungsstück:** Form in `tools/blender/lib/player_clothes.py`, Bildausschnitt in
  `tools/textures/build_player_textures.py`, dann eine Datei in `data/looks/garments/` mit derselben `id`.
- **Neue Frisur:** Funktion in `tools/blender/lib/player_hair.py`, Eintrag in `STYLES` und in `options.tres`. Gibt es eine
  passende Fotovorlage in `tools/blender/humans/wear/hair_*.npz`, genügt zusätzlich ein Eintrag in `PHOTO_HAIR` (`make_player.py`); sie ersetzt die Strähnen.

```powershell
D:\Programme\Blender\blender.exe --background --factory-startup --python tools/textures/build_player_textures.py
python tools/blender/build_models.py player --import
D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe --path . res://tests/art/look_studio.tscn -- --out=C:/Temp/looks
```

Die dritte Zeile ist das Fotostudio: Es fotografiert alle Frisuren und Kleider von vorn und hinten (der Ordner muss
schon bestehen). Mit `--only=uniform_nah,etappen,dialog` macht es nur diese Bilder, `--only=nah` zeigt Gesicht, Hände und Füsse von nahem.
`--only=leute` fotografiert alle Dorfleute, `--only=krawatte` den Krawatteneditor, `--only=schritt` Hosen und Röcke von nahem, `--only=frisur --hair=tolle,iro`
einzelne Frisuren. `--only=bilder` macht die Knopfbilder von Gesichtern, Frisuren, Pfadihemden und den Kleidern in `ICON_GARMENTS` neu, `--only=hemden` nur die
Pfadihemden in den Farben der Stufen (`shirt_icons` in `data/looks/uniforms/`). Danach `--import`.
Die Texturen lassen sich einzeln bauen: `-- hair`, `tiles`, `clothes` oder `icons` am Ende der ersten Zeile.

## Noch offen

- Spezabzeichen und allgemeine Erfolge sieht man nur im Pfadi-Pass, nicht am Hemd.
- Bei weit gespreizten Beinen (Melken, Reiten) schaut im langen Rock die Kniescheibe ein wenig durch den Stoff.
- Es gibt keine Mimik: Die Gesichter lächeln leicht, blinzeln und sprechen aber nicht.
