#!/bin/sh
# Startet den Spielserver im Container. Das Gegenstück zu run_server.ps1 und stop_server.ps1 unter Windows:
#   - Docker will den Container anhalten → stop.txt anlegen, der Server speichert und hört selbst auf (server_watch.gd)
#   - Der Server meldet sich 5 Minuten lang nicht mehr → abbrechen, Docker startet den Container neu
# Alles hinter dem Containernamen geht an den Server weiter, z. B. «--list-backups» oder «--restore=2026-12-26».
set -eu
save=/spielstand
hang_minutes=5

# Als root nur den Ordner übergeben, danach läuft alles mit den Rechten aus der .env (PUID, PGID).
if [ "$(id -u)" = 0 ]; then
	mkdir -p "$save"
	chown -R "$PUID:$PGID" "$save" || echo "Achtung: Der Ordner «spielstand» lässt sich nicht übergeben. Stimmen PUID und PGID in der .env?"
	exec setpriv --reuid="$PUID" --regid="$PGID" --clear-groups "$0" "$@"
fi
if ! touch "$save/.schreibtest" 2>/dev/null; then
	echo "In den Ordner «spielstand» darf nicht geschrieben werden. Bitte PUID und PGID in der .env anpassen."
	exit 1
fi
rm -f "$save/.schreibtest"

# Ein Befehl wie --restore: einmal ausführen, ohne Aufsicht.
case "${1:-}" in
	--list-backups | --restore=* | --list-accounts | --reset-password=* | --land-check) exec /spiel/ScoutgameServer --headless -- "--save-dir=$save" "$@" ;;
esac

# SPIEL_OPTIONEN aus der .env, z. B. --open (ohne Einladungscode). Absichtlich ohne Anführungszeichen: mehrere Wörter sind mehrere Optionen.
/spiel/ScoutgameServer --headless -- --server=24680 "--save-dir=$save" ${SPIEL_OPTIONEN:-} "$@" &
server=$!

# Hängt der Server? Nach dem Start hat er gleich viel Zeit für sein erstes Zeichen.
(
	since_start=0
	while sleep 15; do
		since_start=$((since_start + 15))
		if [ "$since_start" -ge $((hang_minutes * 60)) ] && [ -z "$(find "$save/running.txt" -mmin "-$hang_minutes" 2>/dev/null)" ]; then
			echo "Der Server meldet sich nicht mehr und wird neu gestartet."
			kill -9 "$server"
			exit
		fi
	done
) &
guard=$!

stopping=""
trap 'stopping=1' TERM INT
code=0
wait "$server" || code=$?
if [ -n "$stopping" ]; then
	echo "Der Server speichert und wird beendet …"
	# Wiederholen: Ein Server, der gerade erst startet, räumt ein altes stop.txt weg.
	(while sleep 0.5; do [ -e "$save/stop.txt" ] || echo stop >"$save/stop.txt"; done) &
	asker=$!
	code=0
	wait "$server" || code=$?
	kill "$asker" 2>/dev/null || true
	rm -f "$save/stop.txt"
fi
kill "$guard" 2>/dev/null || true
echo "Server beendet (Code $code)."
exit "$code"
