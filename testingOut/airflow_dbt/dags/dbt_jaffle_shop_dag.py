"""
DAG to run dbt jaffle_shop project: dbt seed, dbt run, dbt test.

Prerequisites:
1. Add Snowflake connection in Airflow UI:
   Admin → Connections → Add
   - Conn Id: snowflake_default
   - Conn Type: Snowflake
   - Account, User, Password, Role, Warehouse, Database, Schema

2. Or set environment variables (used when connection not configured):
   SNOWFLAKE_ACCOUNT, SNOWFLAKE_USER, SNOWFLAKE_PASSWORD,
   SNOWFLAKE_ROLE, SNOWFLAKE_WAREHOUSE, SNOWFLAKE_DATABASE, SNOWFLAKE_SCHEMA
"""

from datetime import datetime, timedelta

from airflow import DAG
from airflow.operators.bash import BashOperator
from airflow.operators.python import PythonOperator
from airflow.providers.snowflake.hooks.snowflake import SnowflakeHook


DBT_PROJECT_DIR = "/usr/local/airflow/dbt/jaffle_shop"
DBT_PROFILES_DIR = "/usr/local/airflow/dbt"


def generate_dbt_profiles(**context):
    """Generate dbt profiles.yml from Airflow Snowflake connection or environment variables."""
    import os

    profiles_content = """jaffle_shop:
  target: dev
  outputs:
    dev:
      type: snowflake
      account: "{account}"
      user: "{user}"
      password: "{password}"
      role: "{role}"
      warehouse: "{warehouse}"
      database: "{database}"
      schema: "{schema}"
      threads: 4
      client_session_keep_alive: false
      query_tag: "dbt_airflow"
"""

    try:
        hook = SnowflakeHook(snowflake_conn_id="snowflake_default")
        conn = hook.get_connection("snowflake_default")

        # Snowflake connection: password from conn.password, extra, or env
        extra = conn.extra_dejson if conn.extra else {}
        password = (
            conn.password
            or extra.get("password")
            or os.environ.get("SNOWFLAKE_PASSWORD", "REPLACE_WITH_STRONG_PASSWORD")
        )

        account = conn.host or extra.get("account", os.environ.get("SNOWFLAKE_ACCOUNT", "KT95190.ap-south-1.aws"))
        user = conn.login or extra.get("user", os.environ.get("SNOWFLAKE_USER", "DBT_USER"))
        role = extra.get("role", os.environ.get("SNOWFLAKE_ROLE", "DBT_ROLE"))
        warehouse = extra.get("warehouse", os.environ.get("SNOWFLAKE_WAREHOUSE", "DBT_WH"))
        database = extra.get("database", os.environ.get("SNOWFLAKE_DATABASE", "ANALYTICS"))
        schema = conn.schema or extra.get("schema", os.environ.get("SNOWFLAKE_SCHEMA", "STAGING"))

    except Exception:
        # Fallback to environment variables
        account = os.environ.get("SNOWFLAKE_ACCOUNT", "KT95190.ap-south-1.aws")
        user = os.environ.get("SNOWFLAKE_USER", "DBT_USER")
        password = os.environ.get("SNOWFLAKE_PASSWORD", "DbtUser#2026!Secure")
        role = os.environ.get("SNOWFLAKE_ROLE", "DBT_ROLE")
        warehouse = os.environ.get("SNOWFLAKE_WAREHOUSE", "DBT_WH")
        database = os.environ.get("SNOWFLAKE_DATABASE", "ANALYTICS")
        schema = os.environ.get("SNOWFLAKE_SCHEMA", "STAGING")

    profiles_dir = os.environ.get("DBT_PROFILES_DIR", DBT_PROFILES_DIR)
    os.makedirs(profiles_dir, exist_ok=True)
    profiles_path = os.path.join(profiles_dir, "profiles.yml")

    content = profiles_content.format(
        account=account,
        user=user,
        password=password,
        role=role,
        warehouse=warehouse,
        database=database,
        schema=schema,
    )

    with open(profiles_path, "w") as f:
        f.write(content)

    print(f"Generated dbt profiles.yml at: {profiles_path}")
    return profiles_path


default_args = {
    "depends_on_past": False,
    "owner": "airflow",
    "retries": 1,
    "retry_delay": timedelta(minutes=2),
    "start_date": datetime(2024, 1, 1, 0, 0, 0),
}

with DAG(
    dag_id="dbt_jaffle_shop",
    default_args=default_args,
    schedule_interval=None,  # Manual or cron: "0 2 * * *" for 2 AM daily
    catchup=False,
    max_active_runs=1,
    tags=["dbt", "jaffle_shop", "snowflake"],
) as dag:

    generate_profiles = PythonOperator(
        task_id="generate_dbt_profiles",
        python_callable=generate_dbt_profiles,
    )

    # Skip dbt deps - jaffle_shop has no external packages (packages: [])
    # dbt deps can fail with exit 2 in Airflow's subprocess context
    dbt_seed = BashOperator(
        task_id="dbt_seed",
        bash_command=f"cd {DBT_PROJECT_DIR} && export DBT_PROFILES_DIR={DBT_PROFILES_DIR} && dbt seed",
    )

    dbt_run = BashOperator(
        task_id="dbt_run",
        bash_command=f"cd {DBT_PROJECT_DIR} && export DBT_PROFILES_DIR={DBT_PROFILES_DIR} && dbt run",
    )

    dbt_test = BashOperator(
        task_id="dbt_test",
        bash_command=f"cd {DBT_PROJECT_DIR} && export DBT_PROFILES_DIR={DBT_PROFILES_DIR} && dbt test",
    )

    generate_profiles >> dbt_seed >> dbt_run >> dbt_test
