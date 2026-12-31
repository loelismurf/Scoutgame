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
docker compose up -d --remove-orphans
echo
echo "Gestartet. Der Einladungscode steht nach etwa einer halben Minute im Protokoll:"
echo "  sudo docker compose logs spiel | grep Einladungscode"
