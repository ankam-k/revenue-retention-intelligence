from pathlib import Path
import sqlite3

import pandas as pd


# Project paths
PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DATA_DIR = PROJECT_ROOT / "data" / "raw"
PROCESSED_DIR = PROJECT_ROOT / "data" / "processed"
DATABASE_PATH = PROCESSED_DIR / "olist.db"


# Map CSV filenames to SQL table names
DATASETS = {
    "olist_customers_dataset.csv": "customers",
    "olist_geolocation_dataset.csv": "geolocation",
    "olist_orders_dataset.csv": "orders",
    "olist_order_items_dataset.csv": "order_items",
    "olist_order_payments_dataset.csv": "payments",
    "olist_order_reviews_dataset.csv": "reviews",
    "olist_products_dataset.csv": "products",
    "olist_sellers_dataset.csv": "sellers",
    "product_category_name_translation.csv":
        "category_translation",
}


def load_datasets():
    """Load raw CSV files into a SQLite database."""

    PROCESSED_DIR.mkdir(parents=True, exist_ok=True)

    print("Starting database ingestion...\n")

    with sqlite3.connect(DATABASE_PATH) as connection:

        for filename, table_name in DATASETS.items():

            file_path = RAW_DATA_DIR / filename

            if not file_path.exists():
                raise FileNotFoundError(
                    f"Missing dataset: {filename}"
                )
#read csv file into a pandas dataframe
            dataframe = pd.read_csv(file_path)
#write the dataframe to the SQLite database, replacing the table if it already exists
            dataframe.to_sql(
                name=table_name,
                con=connection,
                if_exists="replace",
                index=False
            )

            print(
                f"Loaded {table_name:<25} "
                f"{len(dataframe):>10,} rows | "
                f"{len(dataframe.columns)} columns"
            )

    print("\nDatabase ingestion completed.")
    print(f"Database location: {DATABASE_PATH}")


if __name__ == "__main__":
    load_datasets()