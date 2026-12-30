#!/usr/bin/env bash
set -euo pipefail

: "${POSTGRES_PASSWORD:?Set POSTGRES_PASSWORD in .env}"
if [[ $POSTGRES_PASSWORD == *$'\n'* || $POSTGRES_PASSWORD == *$'\r'* ]]; then
    printf '%s\n' 'POSTGRES_PASSWORD must be a single line.' >&2
    exit 1
fi

# The private Unix socket permits maintenance even when the stored password differs.
# psql encrypts the password before sending the role change to PostgreSQL.
printf '%s\n' "$POSTGRES_PASSWORD" "$POSTGRES_PASSWORD" |
    psql --no-psqlrc --no-password --set=ON_ERROR_STOP=1 \
        --host=/var/run/postgresql --username="$POSTGRES_USER" --dbname=postgres \
        --command='\password'
