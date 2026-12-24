# Regeln für Chat, Schnellchat, Emotes und Moderation (Konzept 3: Kommunikation und Sicherheit).
# Datei: data/balancing/chat.tres. Gesperrte Wörter: data/moderation/blocked_words.tres.
class_name ChatConfig
extends Resource

@export_group("Nachrichten")
## Längste erlaubte Nachricht (Zeichen).
@export var max_length: int = 200
## Spam-Schutz: höchstens so viele Nachrichten …
@export var burst_count: int = 5
## … innerhalb so vieler Sekunden.
@export var burst_seconds: float = 10.0
## Dieselbe Nachricht noch einmal innerhalb dieser Zeit wird zusammengefasst («×2»).
@export var repeat_seconds: float = 30.0
## Kanal «Umgebung»: wer in diesem Umkreis (m) steht, liest mit.
@export var local_radius: float = 30.0
## Freier Chat erst nach dieser Quest (Einstieg); vorher nur Schnellchat und Emotes. Leer = sofort.
@export var free_chat_after_quest: String = "main_1_2"

@export_group("Schnellchat und Emotes")
## Vorgefertigte Sätze (werden übersetzt, laufen nicht durch den Filter).
@export var quick_phrases: Array[String] = []
## Emote-ID → was die anderen lesen, z. B. «winkt».
@export var emotes: Dictionary = {}
## Emote-ID → Bewegung der Figur (Name aus FigureMoves).
@export var emote_moves: Dictionary[String, StringName] = {}
## Emote-ID → Bild auf dem Knopf.
@export var emote_icons: Dictionary[String, Texture2D] = {}

@export_group("Melden und Moderation")
## So viele Nachrichten gehen als Zusammenhang mit einer Meldung mit.
@export var report_context: int = 50
## Gründe zur Auswahl beim Melden.
@export var report_reasons: Array[String] = []
## Chatprotokoll auf dem Server: nach so vielen Tagen gelöscht.
@export var log_days: int = 30
