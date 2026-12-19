# Git-Grundlagen: Projekt sichern und Änderungen rückgängig machen

Git speichert «Schnappschüsse» (Commits) deines Projekts. Zu jedem Schnappschuss kannst du jederzeit
zurückkehren. Alles läuft lokal auf deinem PC – GitHub oder ähnliche Dienste sind optional.

Alle Befehle werden in PowerShell oder im Terminal von VS Code **im Projektordner** ausgeführt.

## 1. Täglicher Ablauf

**Was hat sich geändert?**
```powershell
git status
```

**Änderungen im Detail ansehen:**
```powershell
git diff
```

**Änderungen sichern (Commit):**
```powershell
git add .
```
```powershell
git commit -m "Quest Einkaufshilfe: Kaffee-Alternative ergänzt"
```

Tipp: Lieber oft kleine Commits mit klarer Nachricht als selten einen riesigen.

**Verlauf ansehen:**
```powershell
git log --oneline -20
```

## 2. Neue Funktion sicher ausprobieren (Branch)

Ein Branch ist eine Parallelversion. Geht etwas schief, ist der Hauptstand unberührt.

```powershell
git switch -c feature/angeln
```

… arbeiten, committen … Wenn alles funktioniert, zurück zum Hauptstand und übernehmen:

```powershell
git switch main
```
```powershell
git merge feature/angeln
```

Branch verwerfen, wenn die Idee nichts war (löscht nur den Branch, nicht `main`):

```powershell
git switch main
```
```powershell
git branch -D feature/angeln
```

## 3. Änderungen rückgängig machen

| Situation | Befehl | Wirkung |
|---|---|---|
| Eine Datei ist kaputt, noch **nicht committet** | `git restore pfad/zur/datei.gd` | Datei wird auf den letzten Commit zurückgesetzt (ungesicherte Änderungen gehen verloren!) |
| Alles seit dem letzten Commit verwerfen | `git restore .` | Alle ungesicherten Änderungen weg – vorher `git status` prüfen |
| Datei aus `git add` wieder herausnehmen | `git restore --staged pfad/zur/datei.gd` | Änderung bleibt, wird aber nicht mitcommittet |
| Ein **commiteter** Fehler soll rückgängig gemacht werden | `git revert <commit-id>` | Erstellt einen neuen Commit, der den alten aufhebt. **Sicherste Methode** – nichts geht verloren |
| Alten Stand nur **ansehen** | `git switch --detach <commit-id>` | Projekt zeigt den alten Stand; zurück mit `git switch main` |
| Eine einzelne Datei aus einem alten Stand holen | `git restore --source <commit-id> pfad/zur/datei.gd` | Nur diese Datei wird ersetzt |

Die `<commit-id>` findest du mit `git log --oneline` (z. B. `a1b2c3d`).

**Vorsicht:** Befehle wie `git reset --hard` oder `git push --force` löschen Verlauf. Als Einsteiger besser
`git revert` verwenden.

## 4. Versionen markieren

Am Ende jeder Entwicklungsphase einen Tag setzen:

```powershell
git tag -a v0.1-prototyp -m "Ende Phase 2: spielbarer Prototyp"
```

Alle Versionen anzeigen:

```powershell
git tag
```

## 5. Zusätzliche Sicherung

Git schützt vor Fehlern, aber nicht vor einer kaputten Festplatte. Deshalb zusätzlich:

- **Lokale Kopie auf einer externen Festplatte** (Ordner kopieren genügt, inklusive versteckter `.git`-Ordner), oder
- **Privates Repository** bei einem Git-Hosting-Dienst (z. B. GitHub, GitLab, Codeberg). Danach mit
  `git push` hochladen. Bedingungen und Speichergrenzen des Anbieters vorher prüfen.

## 6. Grosse Dateien (später)

3D-Modelle, Texturen und Audio können das Repository gross machen. Solange das Projekt unter ca. 1–2 GB
bleibt, ist normales Git in Ordnung. Wird es grösser, kann **Git LFS** (Large File Storage) eingerichtet
werden – diese Entscheidung kommt dann ins Entscheidungslog.

## 7. Was nicht ins Repository gehört

Die Datei `.gitignore` schliesst bereits aus: den Godot-Cache (`.godot/`), exportierte Spiele, lokale
Spielstände und Server-Daten, Android-Schlüssel und Passwortdateien.
