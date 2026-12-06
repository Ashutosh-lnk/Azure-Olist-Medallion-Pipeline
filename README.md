# Azure End-to-End Data Engineering: Olist E-commerce Medallion Pipeline

An event-driven data pipeline on Azure that ingests Brazilian e-commerce data (Olist, ~100K orders, 2016-2018), cleans and models it through bronze, silver and gold layers, serves it from MS SQL, and visualizes it in Power BI.

## Problem Statement

E-commerce teams need reliable, report-ready data on revenue, customers and delivery performance. Raw CSV exports are messy (untyped columns, duplicates, bad rows) and arrive at unpredictable times. This project automates the full path from raw file to dashboard:

- Files dropped into storage trigger processing automatically
- Data is cleaned, validated and loaded idempotently (safe to re-run)
- Business questions are answered through SQL views and a Power BI dashboard

## Architecture

```
Kaggle CSVs -> LANDING (ADLS Gen2)
   | Storage event trigger (BlobCreated via Event Grid)
   v
ADF: pl_landing_to_bronze (Get Metadata, If, Copy)
   v
BRONZE (CSV, partitioned by ingest_date)
   | ADF: pl_bronze_to_silver (Lookup, Filter, ForEach, Copy)
   v
SILVER (Parquet) <-- Unity Catalog external tables
   | Databricks PySpark: clean, join, DQ checks, MERGE
   v
GOLD (Delta managed tables)
   | JDBC + Key Vault secret scope
   v
MS SQL: gold tables + window-function views
   v
POWER BI DASHBOARD
```

## Tech Stack

| Layer | Tools |
|---|---|
| Storage | Azure Data Lake Storage Gen2 |
| Orchestration | Azure Data Factory (storage event triggers, metadata-driven pipelines) |
| Processing | Azure Databricks, PySpark, Delta Lake, Unity Catalog |
| Security | Azure Key Vault, Databricks secret scopes, managed identities |
| Serving | Azure SQL Database |
| Reporting | Power BI |

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle. Core tables used: orders, order_items, customers, products, product_category_name_translation.

## Pipeline Walkthrough

### 1. Landing to Bronze (event-driven)
Uploading a `.csv` to the `landing` container fires a storage event trigger. The `pl_landing_to_bronze` pipeline checks the file exists and is not empty, then copies it to `bronze/<table>/ingest_date=YYYY-MM-DD/`. Empty or missing files fail the pipeline.

### 2. Bronze to Silver (metadata-driven)
`pl_bronze_to_silver` reads `tables_config.json` using Lookup, Filter and ForEach, then converts each CSV to Parquet. Onboarding a new table needs only one new JSON row, not a new pipeline.

### 3. Silver to Gold (Databricks)
Silver Parquet is exposed as Unity Catalog external tables. PySpark notebooks cast types, standardize text, remove duplicates and build the star schema (`dim_customers`, `dim_products`, `fact_sales`).

### 4. Load to Azure SQL
Gold tables are loaded over JDBC. Credentials live in Azure Key Vault and are read through a Databricks secret scope, so no passwords appear in code.

### 5. SQL Views and Power BI
Window-function views feed the dashboard:

| View | Window function | Business question |
|---|---|---|
| vw_monthly_revenue | LAG | Month-over-month revenue growth |
| vw_revenue_running_total | SUM() OVER, moving average | Cumulative revenue and trend |
| vw_top_products_by_category | DENSE_RANK | Top 3 products per category |
| vw_state_performance | RANK, SUM() OVER () | Revenue and % share by state |
| vw_customer_segments | NTILE | Top spenders, repeat vs one-time |
| vw_delivery_performance | Aggregates + DATEDIFF | Delivery days and late % |
| vw_customer_order_history | ROW_NUMBER, FIRST_VALUE, LAG | Days between a customer's orders |


## Data Quality and MERGE Design

- **Quarantine table:** rows with null or non-positive price, or missing customer/product IDs, go to `gold.fact_sales_rejected` with a `rejected_at` timestamp instead of being silently dropped.
- **Idempotent loads:** a Delta `MERGE` on business keys (`order_id` + `order_item_id` for facts, `customer_id` and `product_id` for dimensions) updates existing rows and inserts new ones, so re-running never creates duplicates.
- **Audit table:** `gold.pipeline_audit` records rows in, rows good and rows rejected for each run.
- **Proof:** the fact table count is identical after running the notebook twice.

## Key Learnings

- Event triggers process data on arrival with no polling, unlike schedules.
- Metadata-driven design scales: new tables are config changes, not code changes.
- External tables keep data in your storage; managed tables are owned by Unity Catalog.
- Use `truncate=true` with JDBC overwrite to preserve SQL keys and types.
- Managed identities and Key Vault remove the need for keys in code.
- Cost control matters: auto-terminating clusters, pausing SQL, timeouts and a budget alert.

## Repository Structure

```
azure-olist-medallion-pipeline/
├── README.md
├── architecture/      architecture diagram
├── adf/               pipeline, trigger and config JSON
├── databricks/        01_explore_clean, 02_build_gold, 03_load_to_sql
├── sql/               olist_gold_reporting.sql
├── powerbi/           dashboard.pbix and screenshots
├── reports/           exported PDF reports
└── screenshots/       pipeline and validation screenshots
```



