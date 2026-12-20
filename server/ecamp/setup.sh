#!/bin/sh
# Einmaliger Schritt vor dem Start der eCamp-API (Dienst «ecamp-setup» in server/docker-compose.yml).
# Läuft bei jedem Start, tut aber nur, was noch fehlt:
#   1. Datenbank auf den Stand des eCamp-Codes bringen (Migrationen; leere Daten, keine Testkonten)
#   2. Anmelde-Schlüssel (JWT) erzeugen, falls im Volume noch keine liegen
set -e
cd /app

migrate-database

if [ ! -f config/jwt/private.pem ]; then
  echo "Scoutgame: erzeuge Anmelde-Schlüssel für eCamp ..."
  echo "$JWT_PASSPHRASE" | openssl genpkey -out config/jwt/private.pem -pass stdin -aes256 \
    -algorithm rsa -pkeyopt rsa_keygen_bits:4096
  echo "$JWT_PASSPHRASE" | openssl pkey -in config/jwt/private.pem -passin stdin -out config/jwt/public.pem -pubout
  chmod 644 config/jwt/*.pem
fi

echo "Scoutgame: eCamp ist eingerichtet."
