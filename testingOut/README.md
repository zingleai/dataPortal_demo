# testingOut - dbt Jaffle Shop + Airflow

This folder contains a sample dbt project (jaffle_shop) integrated with Astronomer Airflow.

## Structure

```
testingOut/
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

## 2. Airflow + dbt (Astronomer)

### Prerequisites

- Install [Astronomer CLI](https://docs.astronomer.io/astro/cli/install-cli)
- Docker Desktop
- Snowflake account

### Setup

```bash
cd airflow_dbt

# Initialize (if not already done)
# astro dev init --name airflow_dbt

# Start Airflow locally
astro dev start
```

- Airflow UI: http://localhost:8080
- Default login: `admin` / `admin` (Astronomer prints it)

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

1. **generate_dbt_profiles** – creates `profiles.yml` from Airflow Snowflake connection
2. **dbt_deps** – `dbt deps`
3. **dbt_run** – `dbt run`
4. **dbt_test** – `dbt test`

Trigger manually from the Airflow UI or set a schedule in the DAG.

### Environment Variables (alternative to connection)

If you prefer env vars instead of Airflow connection:

- `SNOWFLAKE_ACCOUNT`
- `SNOWFLAKE_USER`
- `SNOWFLAKE_PASSWORD`
- `SNOWFLAKE_ROLE`
- `SNOWFLAKE_WAREHOUSE`
- `SNOWFLAKE_DATABASE`
- `SNOWFLAKE_SCHEMA`

Add these to `.env` in `airflow_dbt/` or your deployment config.
