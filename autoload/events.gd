# Globale Signale für Ereignisse, die mehrere Systeme betreffen (siehe Technik-Kapitel 9.4).
#
# Regel: Ein Signal kommt nur hierher, wenn Sender und Empfänger sich nicht kennen sollen.
# Beispiel: Eine Infotafel in der Welt weiss nichts vom HUD – sie meldet nur «zeig diesen Text»,
# und das HUD hört zu.
extends Node

# Die Signale werden von anderen Dateien ausgelöst, deshalb die Warnung «unbenutzt» unterdrücken.

## Ein Objekt in der Welt möchte dem Spieler einen Text zeigen (z. B. eine Infotafel).
@warning_ignore("unused_signal")
signal message_requested(title: String, text: String)

## Ein Menüfenster wurde geöffnet (true) oder alle geschlossen (false).
## Figur und Kamera hören zu und ignorieren dann Bewegung bzw. geben die Maus frei.
@warning_ignore("unused_signal")
signal menu_toggled(is_open: bool)

## Die Karte ist auf- oder zugegangen. Anders als bei menu_toggled geht die Figur weiter; nur der Mauszeiger ist frei (CameraRig).
@warning_ignore("unused_signal")
signal map_toggled(is_open: bool)

## Eine Figur hat geantwortet – das Dialogfenster soll das zeigen.
@warning_ignore("unused_signal")
signal dialog_requested(talk: TalkResult)

## Eine Werkstation wurde benutzt – das Herstellungsfenster soll sich öffnen.
@warning_ignore("unused_signal")
## source: wahlweise ein Knoten mit eigenem Zusatzknopf (Campfire: «Feuer löschen»), sonst null.
signal crafting_requested(station_id: String, station_name: String, source: Node)

## Etwas wurde in einem Fenster von Hand gemacht (Pferd putzen …): Die eigene Figur soll es zeigen (GameData.get_handwork).
@warning_ignore("unused_signal")
signal handwork_shown(place: String)

## Jemand steht an einer Haustür und will einen Streich spielen – das Streich-Fenster soll sich öffnen.
@warning_ignore("unused_signal")
signal prank_requested(door: PrankDoor)

## Eine Knotentafel wurde benutzt – das Knotenfenster soll sich öffnen.
@warning_ignore("unused_signal")
signal knots_requested

## Eine Figur möchte sehen, wie man diesen Knoten knüpft (ohne Tipp) – das Knotenfenster öffnet sich als Prüfung.
@warning_ignore("unused_signal")
signal knot_exam_requested(knot_id: String)

## Ein Übungsposten wurde benutzt – das Kursfenster zu diesem Thema soll sich öffnen.
@warning_ignore("unused_signal")
signal lessons_requested(topic: String)

## Jemand will etwas nachlesen – das Pfadibüchlein soll sich auf dieser Seite öffnen (leer = dort, wo man zuletzt las).
@warning_ignore("unused_signal")
signal handbook_requested(page_id: String)

## Eine Feuerstelle (Campfire) soll für eine Aufgabe vorbereitet werden – das Feuer-Minispiel soll sich öffnen.
@warning_ignore("unused_signal")
signal fire_requested(fire: Node3D)

## Jemand steht am Schiessstand (ArcheryRange) – das Bogenschiessen soll beginnen.
@warning_ignore("unused_signal")
signal archery_requested(archery_range: Node3D)

## Jemand nimmt die Gitarre zur Hand – das Liederfenster soll sich öffnen.
@warning_ignore("unused_signal")
signal songs_requested

## Eine Lagerplanungs-Tafel wurde benutzt – das Lagerfenster soll sich öffnen.
@warning_ignore("unused_signal")
signal camp_requested

## Die offenen Lager eines Gastgebers ansehen (Lagertafel im Dorf, Gespräch). host_id: CampHostData.id
@warning_ignore("unused_signal")
signal open_camps_requested(host_id: String)

## Das Abteilungsfenster soll sich öffnen (Tafel, Materiallager). page: "" = Übersicht, "storage" = Lager.
@warning_ignore("unused_signal")
signal guild_requested(page: String)

## Eine Baustelle (BuildProject) wurde benutzt – das Baustellenfenster soll sich öffnen.
@warning_ignore("unused_signal")
signal project_requested(project: Node3D)

## Das Schild eines Heims wurde benutzt – das Heim-Fenster soll sich öffnen.
@warning_ignore("unused_signal")
signal home_requested(plot: Node3D)

## Ein Bilderbuch (ID aus data/heim/books.json) oder ein Regal ("" = Buch auswählen) wurde geöffnet.
@warning_ignore("unused_signal")
signal book_requested(book_id: String)

## Jemand steht vor dem Kleiderschrank – das Fenster «Aussehen» soll sich öffnen.
@warning_ignore("unused_signal")
signal look_requested

## Jemand steht vor einer Truhe – das Fenster mit der persönlichen Truhe soll sich öffnen.
@warning_ignore("unused_signal")
signal chest_requested


## Stall öffnen (scripts/horses/horse_stable.gd). stable: HorseStable.
@warning_ignore("unused_signal")
signal stable_requested(stable: Node3D)
## Das eigene Pferd, neben dem man steht, pflegen oder satteln.
signal horse_care_requested(horse_id: String)

## Die Bauvorschau wurde gestartet (true) oder beendet (false). Die Kamera rückt dann über die Schulter.
@warning_ignore("unused_signal")
signal build_mode_changed(is_active: bool)

## Umsehen ohne zu gehen (Taste V): Die Figur steht still, der Mauszeiger ist frei – z. B. für die Minikarte.
@warning_ignore("unused_signal")
signal free_look_changed(is_active: bool)

## Das eigene Aussehen wurde geändert und im Profil gespeichert (ClientProfile.get_look).
@warning_ignore("unused_signal")
signal look_changed

## Kurze Meldung für alle Spieler an diesem Bildschirm (z. B. «Anna ist dabei.»).
@warning_ignore("unused_signal")
signal system_message(text: String)

## Ladebild oder Einleitung laufen (true) oder sind vorbei (false): Figur und Kamera warten, das HUD ist unsichtbar.
@warning_ignore("unused_signal")
signal cutscene_toggled(is_running: bool)
## Fotomodus starten (Taste O oder Knopf im Album).
@warning_ignore("unused_signal")
signal photo_mode_requested
