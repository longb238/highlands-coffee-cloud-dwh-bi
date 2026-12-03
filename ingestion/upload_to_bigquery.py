import os
import glob
from google.cloud import bigquery

# Sử dụng biến môi trường hoặc đường dẫn cục bộ (đã chặn trong .gitignore)
CREDENTIALS_PATH = os.getenv("GOOGLE_APPLICATION_CREDENTIALS", "service_account.json")
DATA_FOLDER = os.getenv("DATA_FOLDER", "highlands_data")
DATASET_NAME = "highlands_raw"
LOCATION = "asia-southeast1"

if os.path.exists(CREDENTIALS_PATH):
    os.environ["GOOGLE_APPLICATION_CREDENTIALS"] = CREDENTIALS_PATH

client = bigquery.Client()
project_id = client.project
print(f"[*] Connected to GCP Project: {project_id}")

dataset_id = f"{project_id}.{DATASET_NAME}"
dataset = bigquery.Dataset(dataset_id)
dataset.location = LOCATION
client.create_dataset(dataset, exists_ok=True)
print(f"[*] Dataset '{dataset_id}' is ready in {LOCATION}.")

SCHEMAS = {
    "stores": [
        bigquery.SchemaField("store_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("store_label", "STRING"),
        bigquery.SchemaField("city", "STRING"),
        bigquery.SchemaField("store_format", "STRING"),
        bigquery.SchemaField("opened_date", "DATE"),
        bigquery.SchemaField("seating_capacity", "INTEGER"),
        bigquery.SchemaField("open_hour", "INTEGER"),
        bigquery.SchemaField("close_hour", "INTEGER"),
    ],
    "customers": [
        bigquery.SchemaField("customer_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("customer_label", "STRING"),
        bigquery.SchemaField("home_city", "STRING"),
        bigquery.SchemaField("registered_date", "DATE"),
        bigquery.SchemaField("acquisition_channel", "STRING"),
    ],
    "ingredients": [
        bigquery.SchemaField("ingredient_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("ingredient_name", "STRING"),
        bigquery.SchemaField("base_unit", "STRING"),
        bigquery.SchemaField("reference_unit_cost_vnd", "INTEGER"),
        bigquery.SchemaField("is_perishable", "BOOLEAN"),
    ],
    "products": [
        bigquery.SchemaField("product_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("product_name", "STRING"),
        bigquery.SchemaField("size", "STRING"),
        bigquery.SchemaField("category", "STRING"),
        bigquery.SchemaField("reference_price_ex_vat_vnd", "INTEGER"),
        bigquery.SchemaField("product_type", "STRING"),
    ],
    "product_recipes": [
        bigquery.SchemaField("recipe_line_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("product_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("ingredient_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("quantity_per_unit", "INTEGER"),
    ],
    "promotions": [
        bigquery.SchemaField("promotion_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("promotion_name", "STRING"),
        bigquery.SchemaField("start_date", "DATE"),
        bigquery.SchemaField("end_date", "DATE"),
        bigquery.SchemaField("eligible_channel", "STRING"),
        bigquery.SchemaField("start_hour", "INTEGER"),
        bigquery.SchemaField("end_hour", "INTEGER"),
        bigquery.SchemaField("member_only", "BOOLEAN"),
        bigquery.SchemaField("discount_rate", "FLOAT"),
    ],
    "orders": [
        bigquery.SchemaField("order_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("store_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("customer_id", "STRING", mode="NULLABLE"),
        bigquery.SchemaField("promotion_id", "STRING", mode="NULLABLE"),
        bigquery.SchemaField("ordered_at", "TIMESTAMP", mode="REQUIRED"),
        bigquery.SchemaField("ready_at", "TIMESTAMP", mode="NULLABLE"),
        bigquery.SchemaField("order_status", "STRING"),
        bigquery.SchemaField("order_channel_raw", "STRING"),
        bigquery.SchemaField("gross_sales_vnd", "INTEGER"),
        bigquery.SchemaField("discount_vnd", "INTEGER"),
        bigquery.SchemaField("captured_ex_vat_vnd", "INTEGER"),
        bigquery.SchemaField("refund_vnd", "INTEGER"),
        bigquery.SchemaField("net_sales_vnd", "INTEGER"),
        bigquery.SchemaField("delivery_platform_fee_vnd", "INTEGER"),
        bigquery.SchemaField("refunded_at", "TIMESTAMP", mode="NULLABLE"),
        bigquery.SchemaField("voided_at", "TIMESTAMP", mode="NULLABLE"),
    ],
    "order_items": [
        bigquery.SchemaField("order_item_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("order_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("product_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("ordered_quantity", "INTEGER"),
        bigquery.SchemaField("prepared_quantity", "INTEGER"),
        bigquery.SchemaField("unit_price_ex_vat_vnd", "INTEGER"),
        bigquery.SchemaField("gross_sales_vnd", "INTEGER"),
        bigquery.SchemaField("discount_vnd", "INTEGER"),
        bigquery.SchemaField("refund_vnd", "INTEGER"),
        bigquery.SchemaField("net_sales_vnd", "INTEGER"),
        bigquery.SchemaField("ingredient_cogs_vnd", "INTEGER"),
    ],
    "inventory_daily": [
        bigquery.SchemaField("inventory_day_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("store_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("activity_date", "DATE", mode="REQUIRED"),
        bigquery.SchemaField("ingredient_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("opening_qty", "INTEGER"),
        bigquery.SchemaField("received_qty", "INTEGER"),
        bigquery.SchemaField("recipe_usage_qty", "INTEGER"),
        bigquery.SchemaField("waste_qty", "INTEGER"),
        bigquery.SchemaField("adjustment_qty", "INTEGER"),
        bigquery.SchemaField("closing_qty", "INTEGER"),
        bigquery.SchemaField("unit_cost_vnd", "FLOAT"),
        bigquery.SchemaField("waste_cost_vnd", "FLOAT"),
        bigquery.SchemaField("adjustment_value_vnd", "FLOAT"),
        bigquery.SchemaField("stockout_minutes", "INTEGER"),
        bigquery.SchemaField("stockout_started_at", "TIMESTAMP", mode="NULLABLE"),
        bigquery.SchemaField("stockout_ended_at", "TIMESTAMP", mode="NULLABLE"),
    ],
    "store_daily_operations": [
        bigquery.SchemaField("store_day_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("store_id", "STRING", mode="REQUIRED"),
        bigquery.SchemaField("activity_date", "DATE", mode="REQUIRED"),
        bigquery.SchemaField("is_open", "BOOLEAN"),
        bigquery.SchemaField("open_minutes", "INTEGER"),
        bigquery.SchemaField("peak_staff_hours", "FLOAT"),
        bigquery.SchemaField("offpeak_staff_hours", "FLOAT"),
        bigquery.SchemaField("paid_staff_hours", "FLOAT"),
        bigquery.SchemaField("labor_cost_vnd", "INTEGER"),
        bigquery.SchemaField("rent_cost_vnd", "INTEGER"),
        bigquery.SchemaField("utilities_cost_vnd", "INTEGER"),
        bigquery.SchemaField("local_marketing_cost_vnd", "INTEGER"),
        bigquery.SchemaField("target_net_sales_vnd", "INTEGER"),
    ],
}

csv_files = glob.glob(os.path.join(DATA_FOLDER, "*.csv"))
print(f"[*] Found {len(csv_files)} CSV files in '{DATA_FOLDER}'.")

for file_path in csv_files:
    table_name = os.path.splitext(os.path.basename(file_path))[0]
    if table_name not in SCHEMAS:
        continue

    table_id = f"{dataset_id}.{table_name}"
    print(f"\n[+] Uploading {table_name}.csv -> {table_id}...")

    job_config = bigquery.LoadJobConfig(
        source_format=bigquery.SourceFormat.CSV,
        skip_leading_rows=1,
        schema=SCHEMAS[table_name],
        write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE,
    )

    with open(file_path, "rb") as source_file:
        load_job = client.load_table_from_file(source_file, table_id, job_config=job_config)
    load_job.result()

    dest_table = client.get_table(table_id)
    print(f"[OK] '{table_name}' loaded successfully: {dest_table.num_rows:,} rows.")

print("\n" + "=" * 50)
print("[COMPLETED] All 10 tables uploaded to BigQuery!")
print("=" * 50)