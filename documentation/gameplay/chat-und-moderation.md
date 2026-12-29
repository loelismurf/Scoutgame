# Chat und Moderation

Stand: Block D. Konzept: [Spielsysteme – Kommunikation und Sicherheit](../konzept/03-spielsysteme.md),
[Technik](../konzept/08-technik.md) (Chat: Server filtert, verteilt, protokolliert). Entscheidung: E-031.

## Im Spiel

- **Enter** öffnet den Chat unten links, **Esc** schliesst ihn. Der Knopf links wechselt den Kanal:
  **Umgebung** (wer im Umkreis von 30 m steht), **Gruppe** (Spielgruppe), **Abteilung**. Einen Welt-Chat
  gibt es nicht. Nachrichten in der Umgebung erscheinen auch als Sprechblase über der Figur (bis 22 m).
- **Schnellchat und Emotes:** fertige Sätze («Hallo!», «Brauchst du Hilfe?», «Folge mir!» …) und Emotes
  (winken, Pfadigruss, Daumen hoch, tanzen). Gehen immer – auch vor dem Einstieg und bei gesperrtem Chat.
- **Einstieg:** Freier Chat erst nach der Quest «Die Eule» (main_1_2), vorher nur Schnellchat.
- **Filter:** Gesperrte Wörter werden durch Sternchen ersetzt (auch «a u s e i n a n d e r» geschrieben).
  Nachrichten mit persönlichen Daten (Telefonnummer, E-Mail, Links, Adressen, andere Dienste) werden gar
  nicht verschickt; man bekommt einen Hinweis.
- **Spam-Schutz:** höchstens 200 Zeichen, 5 Nachrichten in 10 Sekunden; dieselbe Nachricht noch einmal
  wird zusammengefasst («×2»).
- **⚙ im Chat:** Kanäle einzeln ausblenden, Modus «Nur Schnellchat».
- **Spielgruppe (K) → In der Nähe:** *Stumm* (Chat und Emotes ausblenden), *Blockieren* (beide sehen und
  hören sich nicht mehr, keine Einladungen; eine gemeinsame Gruppe wird verlassen), *Melden …* mit Grund.
  Die Meldung enthält die letzten 50 Nachrichten, die man selbst gesehen hat.

## Befehle

Ein Text, der mit `/` beginnt, ist ein Befehl. Er geht nie als Nachricht hinaus und geht auch, bevor der freie Chat offen ist.

| Befehl | Wirkung |
|---|---|
| `/haus` (auch `/heim`, `/home`) | zum eigenen Haus, ohne Haus zu Tante Vreni |
| `/lindwil` (auch `/lindenwald`, `/dorf`) | auf den Dorfplatz von Lindwil |
| `/besuch Name` (auch `/zu`, `/tp`) | zu einer Person, wenn sie Ja sagt |
| `/zurück` (auch `/zurueck`, `/back`) | dorthin, wo man zuletzt von weit her heimgereist ist |
| `/ja`, `/nein` | eine Frage beantworten, wie mit den Tasten T und U |
| `/hilfe` | Liste der Befehle |

Reisen geht erst nach der ersten Aufgabe, höchstens einmal pro Minute, nicht aus einer Szene der Geschichte und nicht, solange das eigene Feuer ohne Wache
brennt. Der Server entscheidet (`scripts/coop/travel_service.gd`, `Server.travel`), die Befehle selbst stehen in `scripts/chat/chat_commands.gd` (E-131).

**Fragen von Person zu Person** (Besuch, Feuerwache) zeigt eine kleine Karte am Bildrand. Wer nicht antwortet, hat nach 30 Sekunden Nein gesagt
(`scripts/coop/ask_service.gd`, `scripts/ui/ask_card.gd`).

## Moderation

In der Alpha moderiert der Projektinhaber selbst. Meldungen liegen auf dem Server in `reports/`, das
Protokoll in `chat/` (30 Tage). Werkzeuge im Code: `Server.chat.warn(konto)`, `Server.chat.ban_chat(konto,
stunden)` (0 = aufheben); gespeichert in `moderation.json`. Ein Moderationsfenster folgt in der Alpha.

## Technik

| Teil | Datei |
|---|---|
| Regeln, Verteilung, Melden, Sperren (Server) | `scripts/chat/chat_service.gd` → `Server.chat` |
| Wort- und Datenfilter | `scripts/moderation/text_filter.gd` (`censor`, `contains_personal_data`) |
| Chatfenster | `scripts/ui/chat_box.gd` (im HUD) |
| Sprechblasen | `scripts/ui/figure_text.gd`, gezeichnet von `figure_text_layer.gd` |
| Stumm/Blockieren/Melden | `scripts/ui/group_panel.gd`; `PlayerState.muted`, `PlayerState.blocked` |
| Anfragen | `Client.chat("text"/"quick"/"emote", kanal, inhalt)`, `Client.safety("mute"/"block"/"report", id, wert)` |
| Speichern | `SaveSession` (Protokoll, Meldungen, moderation.json) |
| Test | `tests/integration/test_chat.gd`, `test_travel.gd` |

## Veränderbare Werte (`data/`)

| Datei | Was |
|---|---|
| `data/balancing/chat.tres` | Länge, Spam-Grenzen, Wiederholungszeit, Umkreis, Einstiegs-Quest, Schnellchat-Sätze, Emotes, Meldegründe, Zusammenhang, Aufbewahrung. `emote_moves`: welche Bewegung die Figur zu einem Emote macht |
| `data/balancing/travel.tres` | Reisebefehle: ab welcher Aufgabe, Pause, Ankunftsorte |
| `data/balancing/asks.tres` | Fragen: Zeit zum Antworten, Pause bis zur nächsten Frage |
| `data/moderation/blocked_words.tres` | gesperrte und erlaubte Wörter |

## Noch nicht drin

- Privatnachrichten und Moderationswerkzeuge (zurückgestellt, E-081). Altersgruppen gibt es nicht.
- Moderationsfenster, Kontosperre.
- Wortlisten für Schweizerdeutsch und weitere Sprachen ausbauen.
