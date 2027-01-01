# Netzwerk: zusammen spielen

## Wie startet man ein gemeinsames Spiel?

Beim Start erscheint das **Startmenü** (`scenes/ui/start_menu.tscn`):

| Knopf | Was passiert |
|---|---|
| **Abenteuer beginnen** / **Weiterspielen** | Allein: lokaler Server im selben Programm, niemand kann beitreten |
| **Gemeinsam spielen** → **Beitreten** | Mit einem Server verbinden: Adresse (z. B. `192.168.1.20`) eingeben. Der Port steht unter «Anderen Port verwenden» |

- **Einen Server starten** geht nur über die [Kommandozeile](#ohne-menü-starten-kommandozeile) (E-111): `--server` ohne eigene Figur, `--host`, wenn
  man im selben Programm mitspielen will.
- **Spiel verlassen** im Pausenmenü (Esc) speichert und führt zurück ins Startmenü. Dort kann man die Figur ändern, allein weiterspielen oder
  einem anderen Server beitreten. Verlässt der Host sein Spiel, endet es für alle.
- Der **Spielname** wird nur auf diesem Rechner gemerkt (`user://profile.json`). Der Server prüft ihn
  (`NameFilter`): 3–16 Zeichen, nur Buchstaben, Ziffern, Leerzeichen, `-` und `_`, keine langen
  Ziffernfolgen (Telefonnummern) und kein `@`. Sonst heisst die Figur «Pfadi 42».
- **Im Heimnetz:** Die Adresse des Hosts steht unter Windows in `ipconfig` («IPv4-Adresse»). Beim ersten
  Öffnen fragt die Windows-Firewall – «Private Netzwerke» erlauben.
- **Über das Internet:** Am Router den UDP-Port (Standard **24680**) zum Host-Rechner weiterleiten.
- **Einladungscode** (E-102): Wer zum ersten Mal kommt, braucht den Code des Servers. Der Host findet ihn im Pausenmenü (Esc) unter
  «Freunde einladen» und kann ihn dort kopieren, erneuern oder ausschalten. Ein reiner Server schreibt ihn beim Start in die Ausgabe.
  Wer schon ein Konto hat, kommt immer ohne Code herein, auch nach einem neuen Code.
- **Ohne Aufsicht laufen lassen:** [Dauerbetrieb](dauerbetrieb.md).

### Ohne Menü starten (Kommandozeile)

Nach `--` folgen die Optionen des Spiels:

| Option | Bedeutung |
|---|---|
| `--solo` | Allein spielen |
| `--spieltest` | Spieltest-Modus (allein, frischer Spielstand, Protokoll) |
| `--testwelt[=gitarre]` | [Testwelt](../tutorials/testwelt.md) (allein, alles offen, nichts wird gespeichert) |
| `--host[=Port]` | Server starten und mitspielen: Andere treten über die IP-Adresse dieses Rechners bei |
| `--server[=Port]` | Nur Server, ohne eigene Figur – geht auch mit `--headless` |
| `--join=Adresse[:Port]` | Beitreten |
| `--name=Name` | Spielername |
| `--invite=Code` | Als Gast: Einladungscode, nur beim ersten Beitreten nötig |
| `--open`, `--new-invite`, `--invite-code=FUCHS234` | Als Host/Server: dieses Mal ohne Code · neuen Code erzeugen · diesen Code verwenden |
| `--backup-copy=E:/ordner` | Zweite Kopie der Spielstände auf ein anderes Gerät ([Dauerbetrieb](dauerbetrieb.md)) |
| `--save-dir=user://ordner` | Anderer Speicherordner (z. B. für einen zweiten Server) |
| `--list-backups`, `--restore=JJJJ-MM-TT` | Sicherungen zeigen oder zurückspielen, danach endet das Programm ([Anleitung](../architecture/persistenz.md#sicherung-zurückspielen)) |

Die Optionen gelten nur beim Programmstart, nicht mehr nach «Spiel verlassen».

Einen reinen Server startet die [Server-exe](dauerbetrieb.md) oder, aus dem Projekt:
```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -- --server
```

## Auf einem Rechner ausprobieren

```powershell
.\tests\network\two_instances.ps1 -Gui
```
öffnet zwei Fenster: links den Host «Fuchs», rechts den Gast «Dachs». Ohne `-Gui` läuft dasselbe ohne
Fenster und prüft automatisch, ob sich beide sehen (Ausgabe `NETZWERK-TEST BESTANDEN`). Der Host speichert
dabei in `user://test_saves/net_host`, nie in den echten Spielstand.

## Wie funktioniert es?

| Datei | Aufgabe |
|---|---|
| `scripts/multiplayer/network.gd` (Autoload `Network`) | Verbindung (ENet/UDP), Rolle: `SOLO`, `HOST`, `CLIENT`, `DEDICATED` |
| `scripts/multiplayer/player_sync.gd` (`PlayerSync` in `main.tscn`) | Kommen/Gehen, Namen, Positionen austauschen |
| `scripts/player/remote_player.gd` + `scenes/player/remote_player.tscn` | Figur eines anderen Spielers (ohne Kamera/Eingabe) |
| `scripts/multiplayer/movement_check.gd` | Plausibilitätsprüfung der Bewegung |
| `scripts/multiplayer/name_filter.gd` | Spielernamen prüfen |
| `scripts/multiplayer/game_version.gd` | Passen Client und Server zusammen? |
| `scripts/multiplayer/server_identity.gd` | Ausweis des Servers: feste Kennung, unabhängig von der Adresse |
| `scripts/multiplayer/server_access.gd` | Einladungscode (Datei `access.json` im Speicherordner) |
| `scripts/multiplayer/client_profile.gd` | Lokales Profil (Name, Aussehen, Zugangsschlüssel pro Server) |
| `scripts/main/main.gd` | Reiner Server: eigene Figur abschalten, alles für den Bildschirm weglassen |

**Passt die Spielversion?** (E-085, E-175) Der Server meldet jedem sofort seine Version und einen Stand: eine Prüfsumme über die Netzwerk-Funktionen und
die Kennungen der Spieldaten. Ist der Stand gleich, geht es los. Sonst fragt der Client nach den Einzelheiten (`GameVersion.details`) und entscheidet:

| Unterschied | Beitreten? |
|---|---|
| Neue Farben, Kleider, Texte, Preise, andere Versionsnummer | ja, in beide Richtungen |
| Das **Spiel** kennt mehr als der Server (Gegenstände, Rezepte, Bauten, Aufgaben, Figuren) | ja, mit Hinweis. Was der Server nicht kennt, lehnt er ab |
| Der **Server** kennt mehr als das Spiel, oder eine Aufgabe hat eine andere Zahl von Zielen | nein, mit Meldung, wer den neusten Stand braucht |
| Das **Spiel** hat ein ganz neues Skript mit Netzwerk-Funktionen (`@rpc`) | ja, mit Hinweis |
| Eine Netzwerk-Funktion ist in einem bestehenden Skript dazugekommen oder geändert, oder der Boden im Tannental ist anders | nein, mit derselben Meldung |

Wer möglichst lange ohne neuen Server auskommen will, legt neue `@rpc`-Funktionen darum in ein **eigenes Skript**: Godot nummeriert sie je Skript durch, in
einem bestehenden verschieben sich die folgenden.

**Was genau ist verschieden?** Das steht auf beiden Seiten im Protokoll, sobald jemand mit einem anderen Stand beitreten will (`GameVersion.differences`), zum Beispiel:
```
PlayerSync: Mein Spiel: Version 0.1.0, Stand 04c436c460b491fb. Server: Version 0.1.0, Stand 93ab….
  Netzwerk-Funktionen nur hier (2): client.gd:_receive_prank_world[27], client.gd:_receive_pranks[27]
  Spieldaten nur beim Server (1): ItemData:angelrute
```
Beim Spiel ist das die Ausgabe in Godot oder `user://logs/godot.log`, beim Server die Konsole und auf dem NAS `spielstand/protokoll.txt`. Meldet der Server nichts
(ältere Fassung), kommt die Meldung nach `version_wait_seconds` (`data/balancing/network.tres`). Die Version steht in den Projekteinstellungen
(`application/config/version`) und wird von Hand erhöht, der Stand ändert sich von selbst. Ein neues Skript mit `@rpc` gehört in
`GameVersion.NETWORK_SCRIPTS`; ein Test meldet, wenn es fehlt. Fassungen von vor dieser Prüfung zeigen selbst keine Meldung.
Zum Stand gehören auch alle Werte des Tannentals (`tannental.tres`: Boden, Wege, Bäume) und was in den Dörfern lebt (E-135): Das rechnet jeder Rechner
selbst, und mit anderen Werten stünden Figuren in der Luft.

**Welcher Server ist das?** Danach stellt der Client eine zufällige Frage (`_ask_identity`), der Server unterschreibt sie mit seinem
Ausweis (`ServerIdentity`, Datei `server.json` im Speicherordner). Der Client merkt sich den Zugangsschlüssel unter der Kennung des
Servers, nicht unter seiner Adresse. **Der Server darf also eine neue IP-Adresse, einen neuen Port oder einen neuen Rechner bekommen:**
Speicherordner mitnehmen, starten, fertig. Kann sich ein Server nicht ausweisen, bricht der Client ab, ohne den Schlüssel zu senden.

**Verschlüsselung:** Die ganze Verbindung läuft über DTLS, mit einem neuen Schlüssel bei jedem Start. Mitlesen im selben WLAN oder unterwegs geht
nicht mehr. Grenze: Der Client kann das Zertifikat eines Rechners zu Hause nicht amtlich prüfen. Wer sich aktiv zwischen beide
Programme schaltet und alles weiterreicht, fällt nicht auf. Fassungen von vor E-102 können nicht mehr beitreten und melden, dass der Server nicht antwortet.

**Beitreten:** Der Client sendet `_hello(Name, Zugangsschlüssel, Einladungscode)`. Pro Verbindung gilt nur ein Versuch. Der Server prüft den Namen, gibt dem neuen Spieler einen
freien Platz im Kreis um den Startpunkt, legt eine `RemotePlayer`-Figur an, antwortet mit `_welcome`
(wer ist schon da, wo stehst du, welches Land) und meldet allen anderen `_player_joined`. Vorher schickt der Server einem
Client nichts – so ist dessen Hauptszene sicher geladen (RPCs brauchen auf beiden Seiten denselben Node).

**Welches Land?** (E-135) Mit `_welcome` kommt die Zahl des Landes und das [Landbuch](../architecture/welt-und-zonen.md#das-landbuch), zusammen rund
16 kB. Der Client rechnet mit diesen Werten, nicht mit seinen eigenen Dateien. Alle sehen darum an derselben Stelle dasselbe Land, auch wenn jemand schon
eine neue Gegend hat. Danach muss der Server nichts mehr nachliefern. Kommt im Landbuch ein Modell vor, das es hier nicht gibt, trennt der Client mit
einer Meldung (`GameVersion.land_problem`).

**Bewegung:** Jeder bewegt die eigene Figur selbst (fühlt sich sofort flüssig an). 15-mal pro Sekunde
meldet der Client seine Position. Der Server prüft mit `MovementCheck`, ob die Strecke in der Zeit zu
schaffen war (Renn-Tempo × Reserve + Toleranz; fallen ist immer erlaubt). Unmögliche Sprünge setzt er mit
`_correct_position` zurück. Ebenso oft schickt der Server allen die Positionen aller Figuren.
Bei fremden Figuren springt der Körper sofort an die gemeldete Stelle (damit der Server mit der echten
Position prüft), nur das Aussehen gleitet weich hinterher.

**Stellen der Welt:** Jeder Rechner hat seinen eigenen Nullpunkt der Szene ([Welt und Zonen](../architecture/welt-und-zonen.md#genaue-stellen-in-der-endlosen-welt)).
Übers Netz geht darum nie ein `Vector3` mit einem Ort, sondern immer `WorldPosition.of(ort).pack()` (drei Zahlen mit 64 Bit). Der Empfänger rechnet mit
`WorldPosition.from_list(zahlen).scene()` in seine eigene Szene um. Richtungen und Abstände bleiben `Vector3`.

**Aussehen:** Nach `_welcome` und nach jeder Änderung sendet der Client sein Aussehen (`_submit_look`). Der Server prüft es
(`accept_look`), merkt es sich bis zum Abschied und schickt es allen (`_show_look`). Wer neu dazukommt, erhält alle bekannten.

**Verbindung weg:** Der Client kehrt ins Startmenü zurück und zeigt den Grund an.

## Veränderbare Werte (`data/balancing/network.tres`)

| Wert | Standard | Bedeutung |
|---|---|---|
| `default_port` | 24680 | UDP-Port für Host und Beitreten |
| `max_clients` | 11 | So viele dürfen beitreten (plus Host = 12, Konzept: 8–12 pro Welt) |
| `position_updates_per_second` | 15 | Positionsmeldungen pro Sekunde (Konzept: 10–20) |
| `remote_smoothing` | 14 | Wie direkt fremde Figuren der Meldung folgen (höher = direkter, weniger weich) |
| `speed_tolerance_factor` | 1.6 | Erlaubtes Tempo = Renn-Tempo × Faktor |
| `distance_tolerance` | 2.0 m | Zusätzliche Strecke pro Meldung (Ruckler, Paketverlust) |

## So läuft eine Anfrage

- Fenster und Welt-Objekte fragen über den Autoload `Client` (`scripts/multiplayer/client.gd`). Als Gast geht die Anfrage per RPC an den Server, mit der Position,
  die `PlayerSync.accept_position` prüft. Der Server antwortet mit Ergebnis und neuem Stand, `WorldSync` verteilt Gebäude und leere Sammelpunkte.
- **Konto:** Der Server gibt beim ersten Beitreten einen Zugangsschlüssel (im Profil pro Server gespeichert) und merkt sich nur dessen SHA-256-Wert. Beim Gehen wird
  gespeichert. Derselbe Schlüssel zweimal gleichzeitig wird abgewiesen.

## Grenzen

- Laternen an und aus werden nicht geteilt.
- Positionen gehen an alle, nicht nur an Personen in der Nähe. Bei 12 Personen ist das kein Problem ([Lasttest](../spieltests/lasttest.md)).
