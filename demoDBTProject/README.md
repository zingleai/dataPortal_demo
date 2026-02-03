# demoDBTProject - dbt Jaffle Shop + Airflow

This folder contains a sample dbt project (jaffle_shop) integrated with Astronomer Airflow.

## Structure

```
demoDBTProject/
├── jaffle_shop/           # Standalone dbt project (cloned from dbt-labs/jaffle_shop)
├── profiles.yml           # dbt profiles for local development
├── airflow_dbt/           # Astronomer Airflow project with dbt
│   ├── dbt/jaffle_shop/   # dbt project bundled in Airflow image
│   ├── dags/
│   │   └── dbt_jaffle_shop_dag.py
│   ├── Dockerfile
│   ├── requirements.txt   # dbt-snowflake, apache-airflow-providers-snowflake
│   └── airflow_settings.yaml
└── README.md
```

## 1. dbt Project (jaffle_shop)

### Local dbt usage

```bash
cd jaffle_shop

# Install dbt-snowflake
pip install dbt-snowflake

# Copy profiles - put profiles.yml at ~/.dbt/profiles.yml or set DBT_PROFILES_DIR
cp ../profiles.yml ~/.dbt/profiles.yml
# Edit ~/.dbt/profiles.yml and replace REPLACE_WITH_STRONG_PASSWORD

# Run dbt
dbt deps
dbt seed
dbt run
dbt test
```

## 2. Airflow + dbt (Docker Compose)

### Prerequisites

- Docker and Docker Compose installed
- Snowflake account with credentials
- Ports 80 and 443 open (for production deployment)

### Setup and Run

```bash
cd airflow_dbt

# Set Airflow UID (required for Linux)
export AIRFLOW_UID=50000

# Start Airflow with Docker Compose
sudo docker-compose up -d --build

# Check status
sudo docker-compose ps

# View logs
sudo docker-compose logs -f airflow-webserver
```

### Access Airflow

- **Local Development**: http://localhost:8080 (if bound to 0.0.0.0)
- **Production**: https://airflow.portal.getzingle.com
- **Default login**: `airflow` / `airflow`

### Stop Airflow

```bash
cd airflow_dbt
sudo docker-compose down

# To remove volumes (database data)
sudo docker-compose down -v
```

### Snowflake Connection

Add Snowflake connection in Airflow UI:

1. **Admin** → **Connections** → **Add**
2. **Conn Id**: `snowflake_default`
3. **Conn Type**: Snowflake
4. Fill in:
   - **Host** (Account): `KT95190.ap-south-1`
   - **Login**: `DBT_USER`
   - **Password**: Your Snowflake password
   - **Extra** (JSON):
   ```json
   {
     "role": "DBT_ROLE",
     "warehouse": "DBT_WH",
     "database": "ANALYTICS",
     "schema": "STAGING"
   }
   ```

### DAG: dbt_jaffle_shop

The DAG runs:

1. **generate_dbt_profiles** – creates `profiles.yml` from environment variables or Airflow Snowflake connection
2. **dbt_seed** – `dbt seed` (loads seed data)
3. **dbt_run** – `dbt run` (runs dbt models)
4. **dbt_test** – `dbt test` (runs dbt tests)

**To run the DAG:**
1. Open Airflow UI at https://airflow.portal.getzingle.com
2. Find the `dbt_jaffle_shop` DAG
3. Unpause it if needed (toggle switch on the left)
4. Click the "Play" button to trigger it manually
5. Monitor the task execution in the Graph or Tree view

**Note**: The DAG uses environment variables from `docker-compose.yml` for Snowflake credentials. No Airflow connection setup is required.

### Environment Variables

Snowflake credentials are configured in `docker-compose.yml` as environment variables:

- `SNOWFLAKE_ACCOUNT`: Snowflake account identifier
- `SNOWFLAKE_USER`: Snowflake username
- `SNOWFLAKE_PASSWORD`: Snowflake password
- `SNOWFLAKE_ROLE`: Snowflake role
- `SNOWFLAKE_WAREHOUSE`: Snowflake warehouse
- `SNOWFLAKE_DATABASE`: Snowflake database
- `SNOWFLAKE_SCHEMA`: Snowflake schema

These are automatically used by the `generate_dbt_profiles` task to create the dbt `profiles.yml` file.

### Production Deployment

The setup includes:
- **Nginx reverse proxy** configured for `airflow.portal.getzingle.com`
- **HTTPS/SSL** with Let's Encrypt certificate (auto-renewal enabled)
- **Airflow bound to localhost** (127.0.0.1:8080) for security
- **Proper proxy headers** for Airflow to work behind HTTPS

To update the deployment:
```bash
cd airflow_dbt
sudo docker-compose restart
```

To view logs:
```bash
sudo docker-compose logs -f
```
