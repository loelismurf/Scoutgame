#!/bin/sh
# Startet den Spielserver im Container. Das Gegenstück zu run_server.ps1 und stop_server.ps1 unter Windows:
#   - Docker will den Container anhalten → stop.txt anlegen, der Server speichert und hört selbst auf (server_watch.gd)
#   - Der Server meldet sich 5 Minuten lang nicht mehr → abbrechen, Docker startet den Container neu
# Alles hinter dem Containernamen geht an den Server weiter, z. B. «--list-backups» oder «--restore=2026-12-26».
set -eu
save=/spielstand
hang_minutes=5
# Alles, was der Server meldet, steht auch hier. So bleibt es nach einem Absturz lesbar, auch ohne Docker-Befehle.
log="$save/protokoll.txt"
log_max_bytes=2000000

# Darf dieser Benutzer im Ordner alles, was der Server braucht? Ausprobieren statt Rechte lesen: Auf einer Synology entscheiden
# Zugriffslisten, und die sieht man im Container nicht.
can_write() {
	setpriv --reuid="$1" --regid="$2" --clear-groups sh -c '
		probe="$1/.schreibtest"
		rm -rf "$probe" && mkdir "$probe" && echo test >"$probe/a" && mv "$probe/a" "$probe/b" && rm -r "$probe" &&
		[ -z "$(find "$1" ! -writable -print -quit)" ]' sh "$save" 2>/dev/null
}

# Als root nur den Ordner übergeben, danach läuft alles mit den Rechten aus der .env (PUID, PGID).
if [ "$(id -u)" = 0 ] && [ -z "${BENUTZER:-}" ]; then
	mkdir -p "$save"
	# Nur die Zahl am Anfang zählt: «1026(simon)», wie «id» es zeigt, geht damit auch.
	user="${PUID%%[!0-9]*}"
	group="${PGID%%[!0-9]*}"
	user="${user:-1000}"
	group="${group:-1000}"
	chown -R "$user:$group" "$save" 2>/dev/null || true
	if ! can_write "$user" "$group"; then
		echo "Hinweis: Benutzer $user:$group (PUID und PGID in der .env) darf nicht in den Ordner «spielstand» schreiben."
		echo "Der Server läuft darum im Container als root weiter. Spielen geht normal."
		user=0
		group=0
	fi
	export BENUTZER="$user:$group"
	exec setpriv --reuid="$user" --regid="$group" --clear-groups "$0" "$@"
fi
if ! touch "$save/.schreibtest" 2>/dev/null; then
	echo "In den Ordner «spielstand» darf niemand schreiben, auch root nicht. Ist er schreibgeschützt oder die Festplatte voll?"
	exit 1
fi
rm -f "$save/.schreibtest"

# Ein Befehl wie --restore: einmal ausführen, ohne Aufsicht.
case "${1:-}" in
	--list-backups | --restore=* | --list-accounts | --reset-password=* | --land-check) exec /spiel/ScoutgameServer --headless -- "--save-dir=$save" "$@" ;;
esac

# Ab hier geht jede Meldung an Docker und in protokoll.txt.
pipe=/tmp/protokoll.$$
rm -f "$pipe"
mkfifo "$pipe"
tee -a "$log" <"$pipe" &
exec >"$pipe" 2>&1
rm -f "$pipe"
echo "=== Start $(date '+%Y-%m-%d %H:%M:%S'), Benutzer ${BENUTZER:-$(id -u):$(id -g)}, Server gebaut $(cat /spiel/gebaut.txt 2>/dev/null || echo unbekannt) ==="

# SPIEL_OPTIONEN aus der .env, z. B. --open (ohne Einladungscode). Absichtlich ohne Anführungszeichen: mehrere Wörter sind mehrere Optionen.
/spiel/ScoutgameServer --headless -- --server=24680 "--save-dir=$save" ${SPIEL_OPTIONEN:-} "$@" &
server=$!

# Hängt der Server? Nach dem Start hat er gleich viel Zeit für sein erstes Zeichen. Und wird das Protokoll zu lang?
(
	since_start=0
	while sleep 15; do
		if [ "$(stat -c %s "$log" 2>/dev/null || echo 0)" -gt "$log_max_bytes" ]; then
			cp "$log" "$save/protokoll-alt.txt" && : >"$log"
		fi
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
echo "=== Server beendet $(date '+%Y-%m-%d %H:%M:%S') (Code $code) ==="
sleep 1 # die letzte Zeile muss noch in protokoll.txt ankommen
exit "$code"
