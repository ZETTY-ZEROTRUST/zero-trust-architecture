#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
uba=$(realpath ../../../../uba-analyzer)
runtime_env=../dev/.env
db_env=.uba-db.env

if [[ ! -f "$runtime_env" ]]; then
    printf 'Missing existing runtime settings at %s\n' "$runtime_env" >&2
    exit 1
fi
if [[ ! -f "$uba/.env" ]]; then
    printf 'Create %s/.env with a TYPESAFE_API_KEY entry before continuing.\n' "$uba" >&2
    exit 1
fi
if [[ "${UBA_JEV_ENABLED:-false}" == true ]] &&
   ! grep -qE '^TYPESAFE_API_KEY=[^[:space:]]+' "$uba/.env"; then
    printf 'Set TYPESAFE_API_KEY in %s/.env.\n' "$uba" >&2
    exit 1
fi

if [[ ! -e "$db_env" ]]; then
    (umask 077; set -o noclobber; printf 'ZETTY_UBA_DB_PASSWORD=%s\n' "$(openssl rand -hex 24)" > "$db_env")
fi

(cd "$uba"; bash ./gradlew --offline bootJar)
exec docker compose --env-file "$runtime_env" --env-file "$db_env" \
    -f compose.yaml -f uba.compose.yaml up -d --build --wait
