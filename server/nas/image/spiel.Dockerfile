# Der Spielserver als Docker-Abbild. Gebaut von tools/export/build_docker.ps1; der Ordner «programm» ist der Linux-Export aus Godot.
# Das kleine Debian reicht: Der Server braucht keine Grafik- oder Tonbibliotheken. Zeitzonen und setpriv sind schon dabei.
FROM debian:trixie-slim
COPY programm/ /spiel/
COPY start.sh /spiel/start.sh
RUN chmod 755 /spiel/ScoutgameServer /spiel/start.sh
# Godot legt hier nur Zwischendateien an. Alles, was bleiben muss, liegt in /spielstand.
ENV HOME=/tmp TZ=Europe/Zurich PUID=1000 PGID=1000
WORKDIR /spiel
VOLUME /spielstand
EXPOSE 24680/udp
# Der Server meldet sich beim Speichern jede Minute (running.txt).
HEALTHCHECK --interval=30s --timeout=5s --start-period=120s --retries=3 CMD find /spielstand/running.txt -mmin -5 | grep -q .
ENTRYPOINT ["/spiel/start.sh"]
