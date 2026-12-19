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
