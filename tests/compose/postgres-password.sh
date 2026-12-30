#!/usr/bin/env bash
set -euo pipefail

test_directory=$(mktemp -d "${TMPDIR:-/tmp}/postgres-password-test.XXXXXXXX")
project_name="postgres-password-test-${test_directory##*.}"
project_name=$(printf '%s' "$project_name" | tr '[:upper:]' '[:lower:]')
compose=(docker compose --env-file .env.example -p "$project_name")
cleanup() {
    "${compose[@]}" down --volumes
    rmdir "$test_directory"
}
trap cleanup EXIT

export POSTGRES_PORT=0
export POSTGRES_USER=youtube
export POSTGRES_PASSWORD=youtube_dev
"${compose[@]}" up -d --wait postgres

query() {
    "${compose[@]}" exec -T -e "PGPASSWORD=$POSTGRES_PASSWORD" postgres \
        psql -X -w -h postgres -U youtube -d youtube_api -v ON_ERROR_STOP=1 -Atc "$1"
}

query 'CREATE TABLE password_test (id integer); INSERT INTO password_test VALUES (42);'
export POSTGRES_PASSWORD='test;password@with$punctuation'
"${compose[@]}" up -d postgres-init

init_container=$("${compose[@]}" ps -a -q postgres-init)
test "$(docker wait "$init_container")" = 0
test "$(query 'SELECT id FROM password_test')" = 42

export POSTGRES_PASSWORD=youtube_dev
if query 'SELECT id FROM password_test'; then
    printf '%s\n' 'PostgreSQL still accepts the previous password.' >&2
    exit 1
fi
