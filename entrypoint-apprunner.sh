#!/usr/bin/env bash
set -e

PG_DATA="/var/lib/postgresql/13/main"
PG_CONF="/etc/postgresql/13/main"

# ── 1. Start PostgreSQL ─────────────────────────────────────────────────────
echo "==> Starting PostgreSQL..."
sudo -u postgres /usr/lib/postgresql/13/bin/pg_ctl \
  -D "$PG_DATA" -o "-c config_file=$PG_CONF/postgresql.conf" \
  -l /var/log/postgresql/startup.log start -w -t 30

# ── 2. Create the airflow DB user and database (idempotent) ──────────────────
echo "==> Ensuring airflow database and user exist..."
sudo -u postgres psql -tc "SELECT 1 FROM pg_roles WHERE rolname='airflow'" | grep -q 1 \
  || sudo -u postgres psql -c "CREATE USER airflow WITH PASSWORD 'airflow';"
sudo -u postgres psql -tc "SELECT 1 FROM pg_database WHERE datname='airflow'" | grep -q 1 \
  || sudo -u postgres psql -c "CREATE DATABASE airflow OWNER airflow;"

# ── 3. Airflow DB migration (same as airflow-init in docker-compose) ─────────
echo "==> Running Airflow DB migration..."
airflow db migrate

# ── 4. Sync FAB permissions (creates Admin/Viewer/etc roles) ─────────────────
echo "==> Syncing FAB permissions..."
airflow sync-perm

# ── 5. Create admin user (same as airflow-init in docker-compose lines 91-97)─
echo "==> Creating admin user..."
airflow users create \
  --username "${AIRFLOW_ADMIN_USER:-airflow}" \
  --firstname Airflow \
  --lastname Admin \
  --role Admin \
  --email admin@example.com \
  --password "${AIRFLOW_ADMIN_PASSWORD:-airflow}" || true

# ── 6. Start scheduler in background ─────────────────────────────────────────
echo "==> Starting Airflow scheduler..."
airflow scheduler &

# ── 7. Start webserver in foreground ─────────────────────────────────────────
echo "==> Starting Airflow webserver on port ${AIRFLOW__WEBSERVER__WEB_SERVER_PORT:-8080}..."
exec airflow webserver --port "${AIRFLOW__WEBSERVER__WEB_SERVER_PORT:-8080}"
