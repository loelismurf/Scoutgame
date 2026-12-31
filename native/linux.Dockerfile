# Baut den Rechenkern für Linux: native/src/*.cpp → native/bin/scoutcore.linux.x86_64.so (Spielserver in Docker, documentation/multiplayer/nas.md).
# Nur nötig, wenn sich native/src geändert hat:
#
#   docker build -f native/linux.Dockerfile --output native/bin native
#
# Als Grundlage geht jedes Abbild mit g++, dessen Debian nicht neuer ist als das in server/nas/image/spiel.Dockerfile:
#   docker build --build-arg BAU=gcc:14 …
#
# -ffp-contract=off: Kommazahlen genau wie in GDScript und unter Windows (dort /fp:precise). Sonst dürfte der Compiler Malnehmen und
# Zusammenzählen zusammenfassen, und Bäume stünden beim Server an anderen Orten als bei den Spielenden.
ARG BAU=php:8.2-cli
FROM ${BAU} AS bau
COPY src /src
RUN mkdir /fertig && g++ -shared -fPIC -O2 -std=c++17 -ffp-contract=off -fvisibility=hidden -static-libstdc++ -static-libgcc \
	-DNDEBUG -s -Wall -Wl,--no-undefined /src/land.cpp /src/godot_bridge.cpp -o /fertig/scoutcore.linux.x86_64.so

FROM scratch
COPY --from=bau /fertig/ /
