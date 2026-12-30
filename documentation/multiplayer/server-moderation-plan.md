# Plan: Server-Betrieb (Stand 2026-12-25)

**Schritt 1 (Spielstände sicher) ist umgesetzt** (E-080, [Persistenzmodell](../architecture/persistenz.md#9-sichere-daten-auf-dem-server)).

Entscheide des Entwicklers vom 2026-12-25:
- **Moderation wird vorerst nicht gebaut.** Filter, Stummschalten, Blockieren und Melden bleiben, wie sie sind.
- **Keine Altersgruppen** (E-081).
- **Exe des Spiels erst auf Ansage.** Die Server-exe für Windows gibt es seit dem 2026-12-30 (E-168) → [Der Server](dauerbetrieb.md#server-exe).

## Nächste Schritte

| Nr. | Schritt | Inhalt | Stand |
|---|---|---|---|
| 1 | **Spielstände sicher** | Vollständige Sicherung, Rettung beschädigter Dateien, Zurückspielen | erledigt |
| 2a | **Konto bleibt bei neuer Adresse** | Ausweis des Servers (E-082) | erledigt |
| 2b | **Zutritt** | Prüfung der Spielversion (E-085), Einladungscode und verschlüsselte Verbindung (E-102) → [Netzwerk](netzwerk.md) | erledigt |
| 3 | **Dauerbetrieb** | Neustart nach Absturz, Kopie der Sicherungen auf ein zweites Gerät, Sicherung der eCamp-Datenbank (E-103) → [Dauerbetrieb](dauerbetrieb.md) | erledigt |
| – | Moderation, Kontosperren, Privatnachrichten | siehe unten | zurückgestellt |
| 4 | **Server-exe** | Windows, ohne Grafik (E-168) → [Der Server](dauerbetrieb.md#server-exe) | erledigt |
| – | Exe des Spiels, Server-exe für Linux | | auf Ansage |

## Bekannte Lücken

| Lücke | Folge |
|---|---|
| Zweite Kopie nur, wenn man sie einschaltet | Ohne `-BackupCopy` liegen alle Kopien auf derselben Festplatte |
| Zertifikat nicht amtlich geprüft | Mitlesen ist verhindert, ein aktives Dazwischenschalten nicht ([Netzwerk](netzwerk.md)) |
| ~~Keine Prüfung der Spielversion~~ | Erledigt (E-085): Beim Beitreten steht, wer den neusten Stand braucht |

## Zurückgestellt: Moderation

Damit es später nicht vergessen geht: Chatsperre und Verwarnung (`ChatService.ban_chat`, `warn`) kann niemand auslösen,
Meldungen liegen nur als Dateien in `reports/`, es gibt keine Kontosperre, und Melden geht nur, solange die Person da ist.
Das Konzept verlangt eine Person, die Meldungen liest, bevor fremde Jugendliche mitspielen (Risiko 20).
