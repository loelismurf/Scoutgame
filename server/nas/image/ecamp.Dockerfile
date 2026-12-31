# eCamp-API mit der Spiel-Brücke und dem Einrichtungsschritt darin, damit auf dem NAS keine einzelnen Dateien eingebunden werden müssen.
# Die Grundlage baut tools/export/build_docker.ps1 aus dem unveränderten eCamp-Klon (AGPL-3.0, https://github.com/ecamp/ecamp3).
ARG ECAMP_API=scoutgame-ecamp-api:devel
FROM ${ECAMP_API}
COPY ecamp/setup.sh /scoutgame/setup.sh
COPY camp-bridge/bridge.php /bridge/bridge.php
RUN chmod 644 /scoutgame/setup.sh /bridge/bridge.php
