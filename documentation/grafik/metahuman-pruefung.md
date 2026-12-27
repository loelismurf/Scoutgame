# Prüfung: MetaHuman statt MakeHuman?

Stand 2026-12-27, nur gelesen und nicht ausprobiert. Frage des Entwicklers: Liefert MetaHuman bessere Menschen als die heutigen (E-115, E-116)?

**Entscheid (2026-12-27, E-118):** Alle Menschen kommen aus demselben Generator, und das ist MakeHuman, weil MetaHuman keine Kinder kennt. Die Probe unten entfällt. Die Prüfung
bleibt hier als Grundlage, falls sich das ändert.

**Ergebnis:** Ja, bei Erwachsenen sehr wahrscheinlich deutlich bessere Gesichter, Augen und Haare. Es ist erlaubt und technisch möglich, auch mit Godot. Zwei Punkte sind
offen: Kinder und die Bildrate. Darum zuerst eine Probe mit einer Person, dann der Entscheid.

| Punkt | Befund | Quelle |
|---|---|---|
| Lizenz | Unter 1 Mio. USD Umsatz pro Jahr kostenlos, in jeder Engine erlaubt, keine Abgabe bei anderen Engines | [Epic, Lizenz und FAQ](https://www.metahuman.com/license) |
| Verbot | Nicht zum Trainieren oder Testen von KI und nicht für Datenbanken verwenden | gleiche Seite |
| Erstellen | Nur im Unreal Editor ab 5.6 | [Epic, MetaHuman Creator](https://dev.epicgames.com/documentation/metahuman/metahuman-creator-in-unreal-engine) |
| Weg nach Godot | GoDNA: ein Klick in Unreal, dann Import mit einem Skelett (rund 100 Knochen), Haarflächen und Texturen. Einfache Fassung gratis, mit Haut- und Haar-Shadern ab 7 USD, mit Mimik ab 21 USD. Beta von einer Einzelperson | [GoDNA](https://danikakes.itch.io/godna) |
| Computer | Epic empfiehlt RTX 3070 mit 8 GB, 32 GB RAM und 16 Kerne. Hier: RTX 3060, 64 GB RAM, genug Platz auf D: | [Epic, Hardware](https://dev.epicgames.com/documentation/en-us/metahuman/metahuman-hardware-requirements-in-unreal-engine) |
| Speicher pro Person | Stufe «Optimized» unter 100 MB, Filmqualität 1 bis 2 GB | [Epic, Assembly](https://dev.epicgames.com/documentation/metahuman/assembly) |
| Kinder | Epics Anleitung nennt keine Kinder- oder Jugendkörper; im Forum gibt es nur Umwege | [Körper-Werkzeuge](https://dev.epicgames.com/documentation/metahuman/metahuman-creator-head-and-body-tools-in-unreal-engine), [Forum](https://forums.unrealengine.com/t/how-to-build-a-child-in-metahuman-ue5-6/2547352/3) |

## Was das für uns heisst

- **16 von 20 Dorfleuten** sind erwachsen oder fast erwachsen und kämen in Frage. **Mia, Jonas, Noa und Nino** sind Kinder und blieben vorerst bei MakeHuman. Der Unterschied
  zwischen beiden Arten könnte auffallen.
- **Spielfigur:** Sie ist jugendlich, hat 10 Gesichter, 3 Staturen, 35 Kleidungsstücke und die Uniformen. Das alles müsste auf einen MetaHuman-Körper übertragen werden. Das
  lohnt sich erst, wenn die Dorfleute überzeugen.
- **Kleider:** Halstuch, Schürze, Hut und Kleider aus dem Projekt lassen sich voraussichtlich mit `tools/blender/lib/human.py` übertragen, weil es jedes Stück auf jeden Körper anpasst.
- **Handarbeit:** Heute entsteht eine Person aus zwei Zeilen Daten. Ein MetaHuman wird im Unreal Editor von Hand gestaltet; wie weit sich das per Skript steuern lässt, ist nicht geprüft.
- **Bildrate:** Ultra liegt vor Personen heute bei 73 bis 106 FPS, Max bei 39 bis 63. Reserve gibt es also vor allem in «Hoch». Die Probe muss das messen.
- **Engine:** Wegen MetaHuman braucht es keinen Wechsel zu Unreal, weil Epic andere Engines ausdrücklich erlaubt.

## Offen

- Der volle Vertragstext von Unreal ist nicht gelesen. Vor dem Einsatz klären: Dürfen die exportierten Dateien in einem öffentlichen Git-Repository liegen?
- Wie viele Dreiecke und Haarflächen eine Person in «Optimized» wirklich hat; Epic nennt keine Zahlen.

## Die Probe

1. Der Entwickler installiert Unreal ab 5.6 mit dem Zusatz MetaHuman Creator (Epic-Konto und Vertrag bestätigt nur er selbst) und den GoDNA-Export.
2. Er gestaltet eine Person, am besten Förster Rüegg: Gesicht, Bart und Haut zeigen den Unterschied am besten.
3. Export in «Optimized», Import in Godot, Kleider und Bewegungen des Projekts anpassen.
4. Vergleich im Fotostudio und im Dorf, Bildrate in Hoch und Ultra.

**Übernehmen, wenn** das Gesicht im Spiel aus Gesprächsabstand klar besser ist, Ultra über 60 FPS bleibt und die Kinder daneben nicht wie aus einem anderen Spiel wirken.
