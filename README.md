# SQL Data Warehouse Project (PostgreSQL)

This is a personal learning project where I build a data warehouse from scratch using **PostgreSQL** and the **Medallion Architecture** (Bronze, Silver, Gold). The goal of this project is to practice designing an ETL pipeline in SQL—starting from raw CSV files coming from two different source systems (CRM and ERP), cleaning and standardizing the data, and finally exposing it in an analytics-ready **Star Schema**.

---

## Architecture & Data Flow

The warehouse is split into three PostgreSQL schemas inside the `data_warehouse` database, following the Medallion Architecture:

![Data Flow Diagram](docs/data_flow_diagram.jpg)

1. **Bronze Layer (`bronze`)**  
   Stores raw data loaded directly from the source CSV files without changing its structure. Data is loaded using the `bronze.load_bronze()` stored procedure, which truncates each table before running `COPY` to avoid duplicates during full reloads. The procedure also measures execution time for each table and includes basic error handling.

2. **Silver Layer (`silver`)**  
   Contains cleaned, standardized, and transformed data ready for modeling. The `silver.load_silver_data()` procedure handles:
   - Removing duplicate records (keeping the most recent customer entry) and filtering out invalid IDs
   - Trimming unwanted spaces from text fields
   - Mapping short codes to readable values (e.g., gender, marital status, product lines, and country names)
   - Splitting composite keys (`prd_key` into `prd_cat_id` and `prd_key`) and fixing ERP customer ID prefixes
   - Converting integer dates into proper `DATE` values and handling invalid or future dates
   - Calculating historical product end dates using `LEAD()`
   - Recalculating missing, zero, or inconsistent sales and price values
   - Adding a `dwh_create_date` metadata column to track load timestamps

3. **Gold Layer (`gold`)**  
   Business-ready layer built with SQL views organized as a **Star Schema** for reporting and analysis:
   - `gold.dim_customers` – combines CRM customer info with ERP demographic and location data, resolves gender values, and generates a `customer_key` surrogate key.
   - `gold.dim_products` – merges CRM product details with ERP categories, filters out historical product versions, and generates a `product_key` surrogate key.
   - `gold.fact_sales` – connects sales transactions to the customer and product dimensions using surrogate keys.

![Sales Data Mart Star Schema](docs/gold/data_model.jpg)

---

## Repository Structure

```text
sql-data-warehouse-learn/
├── datasets/
│   ├── source_crm/            # Raw CRM CSV files (cust_info, prd_info, sales_details)
│   └── source_erp/            # Raw ERP CSV files (CUST_AZ12, LOC_A101, PX_CAT_G1V2)
├── docs/
│   ├── bronze/                # Bronze layer relations diagram
│   ├── silver/                # Silver layer relations diagram
│   ├── gold/                  # Gold layer relations & Star Schema diagrams
│   ├── data_catalog.md        # Column descriptions for the Gold layer
│   ├── data_flow_diagram.jpg  # End-to-end data flow diagram
│   └── naming_conventions.md  # Naming rules for tables, columns, and procedures
├── scripts/
│   ├── init_database.sql      # Creates the data_warehouse database and schemas
│   ├── bronze/
│   │   ├── init_tables.sql    # Creates Bronze layer tables
│   │   └── load_bronze.sql    # Stored procedure to load CSV files into Bronze
│   ├── silver/
│   │   ├── init_tables.sql    # Creates Silver layer tables
│   │   └── load_silver.sql    # Stored procedure to clean and load data into Silver
│   └── gold/
│       └── init_gold.sql      # Creates Gold layer dimension and fact views
├── tests/
│   ├── test_silver.sql        # Data quality checks for Silver tables
│   └── test_gold.sql          # Surrogate key and referential integrity checks for Gold
└── LICENSE
```

---

## How to Run

### Prerequisites
- PostgreSQL installed locally (you can use `psql`, pgAdmin, or any other SQL client).

### Execution Steps

1. **Create the database and schemas**  
   Run `scripts/init_database.sql`.
   > **Warning (PostgreSQL):** PostgreSQL does not support the `USE` statement like SQL Server. If you run the script in `psql`, `\c data_warehouse` will switch databases automatically. If you use **pgAdmin** or another GUI tool, run Part 1 on the `postgres` database, then open a Query Tool on `data_warehouse`, comment out `\c data_warehouse`, and run Part 2.

2. **Initialize and load the Bronze layer**  
   - Run `scripts/bronze/init_tables.sql` to create all raw tables.
   - Open `scripts/bronze/load_bronze.sql` and update the CSV file paths (`/path/to/sql-data-warehouse-project/datasets/...`) to match the absolute path on your machine.
   - Run `scripts/bronze/load_bronze.sql` to create and execute the procedure. Next time the source files change, you can simply run:
     ```sql
     CALL bronze.load_bronze();
     ```

3. **Initialize and load the Silver layer**  
   - Run `scripts/silver/init_tables.sql` to create the Silver tables.
   - Run `scripts/silver/load_silver.sql` to create the cleaning procedure and load the data (later you can just run `CALL silver.load_silver_data();`).

4. **Create the Gold layer views**  
   - Run `scripts/gold/init_gold.sql` after the Silver layer is loaded.

5. **Run data quality tests**  
   - Run `tests/test_silver.sql` and `tests/test_gold.sql`.
   - Every query in both test scripts is expected to return an **empty result set**.

---

## Documentation

More details about the project design and conventions can be found in the `docs/` folder:
- [Data Catalog](docs/data_catalog.md) – descriptions of the Gold layer views and their columns
- [Naming Conventions](docs/naming_conventions.md) – rules used across schemas, tables, keys, and stored procedures
- Layer relation diagrams: [Bronze](docs/bronze/bronze_layer_relations.jpg), [Silver](docs/silver/silver_layer_relations.jpg), [Gold](docs/gold/gold_layer_relations.jpg)

---

## About Me

Hi, I'm **Łukasz Hołowacz**, and I've been interested in programming for a long time. I graduated from ZSCHiE in Gdynia with a Programming Technician diploma (INF.03 and INF.04 qualifications), and I'm currently studying Computer Science part-time at Gdańsk University of Technology.

Alongside my studies, I work full-time on the museum ship *Dar Pomorza*. Lately, I've gotten really interested in data engineering, so I build projects like this one outside of university to get more practical experience with SQL and data architecture. Outside of computers, I'm into endurance sports (especially triathlon), taking care of animals and aquariums, and working on older cars.

---

## License

This project is licensed under the [MIT License](LICENSE).
