In @demoDBTProject folder, can you create a sample dbt project, code models and seed data.
Use git clone https://github.com/dbt-labs/jaffle_shop.git
cd jaffle_shop


For dbt profiles use:
# dbt profiles for jaffle_shop
# Place this at ~/.dbt/profiles.yml or set DBT_PROFILES_DIR
# In Airflow: credentials come from Airflow Connection 'snowflake_default'

jaffle_shop:
  target: dev
  outputs:
    dev:
      type: snowflake
      account: "KT95190.ap-south-1.aws"

      user: "DBT_USER"
      password: "DbtUser#2026!Secure"

      role: "DBT_ROLE"
      warehouse: "DBT_WH"

      database: "ANALYTICS"
      schema: "STAGING"

      threads: 4
      client_session_keep_alive: false
      query_tag: "dbt_local"



install dbt snowflake python library as well.
Use only @demoDBTProject folder

setup airflow:
4.1 Install Astronomer CLI

Follow Astronomer install instructions for your OS, then:

mkdir airflow_dbt
cd airflow_dbt
astro dev init
astro dev start


This starts Airflow locally (Docker). You’ll get:

Airflow UI: http://localhost:8080

Default login often admin/admin (Astronomer will print it)


can you run using airflow:

You package dbt project into your Airflow image and run:

dbt deps

dbt run

dbt test

Steps:

Copy your dbt project into the Airflow project:

airflow_dbt/dbt/jaffle_shop (for example)

Add dbt dependencies to Airflow Docker image (in Astronomer’s Dockerfile):

install dbt-snowflake

Provide Snowflake credentials to Airflow as environment variables or an Airflow Connection.

Airflow connection (UI):

Admin → Connections → Add

Conn Id: snowflake_default

Conn Type: Snowflake

Fill: account, user, password, role, warehouse, database, schema

Then your DAG calls a BashOperator (or PythonOperator) to run dbt commands.


-- ============================================================
-- Snowflake bootstrap for dbt (DB, schemas, WH, role, user)
-- Run as ACCOUNTADMIN
-- ============================================================

-- 0) Use admin role
USE ROLE ACCOUNTADMIN;

-- 1) Create role
CREATE ROLE IF NOT EXISTS DBT_ROLE;

-- 2) Create warehouse
CREATE WAREHOUSE IF NOT EXISTS DBT_WH
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE;

-- 3) Create database + schemas
CREATE DATABASE IF NOT EXISTS ANALYTICS;
CREATE SCHEMA IF NOT EXISTS ANALYTICS.RAW;
CREATE SCHEMA IF NOT EXISTS ANALYTICS.STAGING;
CREATE SCHEMA IF NOT EXISTS ANALYTICS.MART;

-- 4) Create user (change password!)
CREATE USER IF NOT EXISTS DBT_USER
  PASSWORD = 'DbtUser#2026!Secure'
  DEFAULT_ROLE = DBT_ROLE
  DEFAULT_WAREHOUSE = DBT_WH
  DEFAULT_NAMESPACE = ANALYTICS.STAGING
  MUST_CHANGE_PASSWORD = FALSE;

ALTER USER DBT_USER
  SET DEFAULT_ROLE = DBT_ROLE,
      DEFAULT_WAREHOUSE = DBT_WH,
      DEFAULT_NAMESPACE = ANALYTICS.STAGING;

-- 5) Grant role to user
GRANT ROLE DBT_ROLE TO USER DBT_USER;

-- *** FIX: Also grant DBT_ROLE to the current admin user so we can test it ***
GRANT ROLE DBT_ROLE TO ROLE ACCOUNTADMIN;

-- 6) Grants required by dbt
GRANT USAGE ON WAREHOUSE DBT_WH TO ROLE DBT_ROLE;
GRANT USAGE ON DATABASE ANALYTICS TO ROLE DBT_ROLE;
GRANT USAGE ON SCHEMA ANALYTICS.RAW TO ROLE DBT_ROLE;
GRANT USAGE ON SCHEMA ANALYTICS.STAGING TO ROLE DBT_ROLE;
GRANT USAGE ON SCHEMA ANALYTICS.MART TO ROLE DBT_ROLE;

GRANT CREATE TABLE, CREATE VIEW, CREATE STAGE, CREATE FILE FORMAT
  ON SCHEMA ANALYTICS.STAGING TO ROLE DBT_ROLE;
GRANT CREATE TABLE, CREATE VIEW
  ON SCHEMA ANALYTICS.MART TO ROLE DBT_ROLE;

-- 7) Future grants
GRANT SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES
  ON FUTURE TABLES IN SCHEMA ANALYTICS.STAGING TO ROLE DBT_ROLE;
GRANT SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES
  ON FUTURE TABLES IN SCHEMA ANALYTICS.MART TO ROLE DBT_ROLE;
GRANT SELECT
  ON FUTURE VIEWS IN SCHEMA ANALYTICS.STAGING TO ROLE DBT_ROLE;
GRANT SELECT
  ON FUTURE VIEWS IN SCHEMA ANALYTICS.MART TO ROLE DBT_ROLE;

-- 8) Smoke test (run as DBT_ROLE to confirm access)
USE ROLE DBT_ROLE;
USE WAREHOUSE DBT_WH;
USE DATABASE ANALYTICS;
USE SCHEMA STAGING;

CREATE OR REPLACE TABLE STAGING._dbt_smoketest (id INT);
INSERT INTO STAGING._dbt_smoketest VALUES (1);
SELECT * FROM STAGING._dbt_smoketest;

-- Switch back to ACCOUNTADMIN for verification queries
USE ROLE ACCOUNTADMIN;

-- Verification
SELECT CURRENT_ROLE(), CURRENT_USER();
SELECT CURRENT_ACCOUNT(), CURRENT_REGION();
SHOW USERS LIKE 'DBT_USER';
ALTER USER DBT_USER SET PASSWORD = 'DbtUser#2026!Secure';
DESC USER DBT_USER;
SHOW GRANTS TO USER DBT_USER;