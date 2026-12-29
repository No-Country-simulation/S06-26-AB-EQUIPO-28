#!/usr/bin/env bash
set -euo pipefail

: "${PGHOST:?Set PGHOST to the PostgreSQL host}"
: "${PGDATABASE:?Set PGDATABASE to the PostgreSQL database name}"
: "${PGUSER:?Set PGUSER to the PostgreSQL username}"
: "${PGPASSWORD:?Set PGPASSWORD to the PostgreSQL password}"

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
dataset_dir="$(cd -- "$script_dir/.." && pwd)"

cd "$dataset_dir"
psql --no-psqlrc --set=ON_ERROR_STOP=1 \
  --host="$PGHOST" \
  --port="${PGPORT:-5432}" \
  --username="$PGUSER" \
  --dbname="$PGDATABASE" \
  --file="scripts/load-visent-data.sql"
