#!/bin/sh
# Erster Start und jede neue Version: Abbilder laden, alles starten. Aufruf auf dem NAS:  sudo sh starten.sh
set -e
cd "$(dirname "$0")"
mkdir -p spielstand sicherung
for file in abbilder/*.tar.gz; do
	[ -e "$file" ] || continue
	echo "Lade $file …"
	docker load -i "$file"
done
# Das Spiel läuft auch ohne eCamp. Ein Fehler dort darf hier also nicht abbrechen.
docker compose up -d --remove-orphans || echo "Achtung: Nicht alles ist gestartet (siehe oben). Das Spiel geht auch ohne eCamp."

echo
echo "Warte auf den Spielserver …"
tries=0
# running.txt schreibt der Server jede Minute neu, solange er läuft.
until docker compose exec -T spiel find /spielstand/running.txt -mmin -2 2>/dev/null | grep -q running; do
	tries=$((tries + 1))
	if [ "$tries" -ge 30 ]; then
		echo "Der Spielserver meldet sich nicht. Seine letzten Zeilen:"
		docker compose logs --tail 30 spiel
		exit 1
	fi
	sleep 2
done
docker compose logs --no-log-prefix spiel | grep -E "=== Start|Einladungscode" | tail -n 2 || true
echo "Der Spielserver läuft. Seine Meldungen stehen in spielstand/protokoll.txt."
