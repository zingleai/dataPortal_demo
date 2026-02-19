#!/usr/bin/env bash
set -e

echo "==> Running Airflow DB migration..."
airflow db migrate

echo "==> Creating default admin user (if not exists)..."
airflow users create \
  --username "${AIRFLOW_ADMIN_USER:-airflow}" \
  --firstname Airflow \
  --lastname Admin \
  --role Admin \
  --email admin@example.com \
  --password "${AIRFLOW_ADMIN_PASSWORD:-airflow}" || true

echo "==> Starting Airflow scheduler in background..."
airflow scheduler &

echo "==> Starting Airflow webserver on port ${AIRFLOW__WEBSERVER__WEB_SERVER_PORT:-8080}..."
exec airflow webserver --port "${AIRFLOW__WEBSERVER__WEB_SERVER_PORT:-8080}"
