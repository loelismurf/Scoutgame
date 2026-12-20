# Regeln und Fristen für Spielerabteilungen (Konzept 5.2 und 5.5). Datei: data/balancing/guilds.tres.
class_name GuildConfig
extends Resource

@export_group("Gründen und Beitreten")
## Gründen erst nach diesem Story-Kapitel (Zähler «story_chapter»).
@export var found_after_chapter: int = 2
@export var max_members: int = 30
@export var name_min_length: int = 3
@export var name_max_length: int = 24
@export var description_max_length: int = 120

@export_group("Lagerplätze")
## Plätze auf der Abteilungswiese: ID → Anzeigename. Jeder Platz gehört höchstens einer Abteilung.
## In der Welt steht dazu ein GuildPlot-Knoten mit derselben ID (scenes/guilds/guild_plot.tscn).
@export var plots: Dictionary = {}

@export_group("Materiallager")
## So viele Gegenstände darf ein Mitglied pro Tag entnehmen (Materialverantwortliche: unbegrenzt).
@export var withdraw_daily_limit: int = 10
## Einträge im Protokoll (ältere fallen weg).
@export var log_max_entries: int = 200

@export_group("Chronik (Block E)")
## Einträge in der Chronik (ältere fallen weg).
@export var chronicle_max_entries: int = 300
## Meilenstein-Eintrag, wenn die Abteilung so viele Mitglieder erreicht.
@export var member_milestones: Array[int] = [5, 10, 20, 30]
## Meilenstein-Eintrag beim so-vielten Lager der Abteilung (das erste Lager steht sowieso drin).
@export var camp_milestones: Array[int] = [5, 10, 25, 50]

@export_group("Inaktivität (Tage, echte Zeit)")
## «Aktiv» = in so vielen Tagen mindestens einmal eingeloggt.
@export var inactive_days: int = 30
## Alle Mitglieder so lange inaktiv → Abteilung ruht (nichts wird gelöscht).
@export var dormant_days: int = 90
## Wer eine Leitungswahl starten darf, wenn alle Leitenden inaktiv sind: so lange dabei.
@export var election_min_membership_days: int = 14
## So lange läuft eine Abstimmung.
@export var vote_days: int = 3
