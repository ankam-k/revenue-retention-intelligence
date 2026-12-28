import sqlite3
from pathlib import Path


BASE_DIR = Path(__file__).resolve().parent.parent
DB_PATH = BASE_DIR / "data" / "processed" / "olist.db"


INDEXES = {
    "idx_orders_order_id":
        "orders(order_id)",

    "idx_orders_customer_id":
        "orders(customer_id)",

    "idx_orders_status":
        "orders(order_status)",

    "idx_orders_purchase_timestamp":
        "orders(order_purchase_timestamp)",

    "idx_order_items_order_id":
        "order_items(order_id)",

    "idx_payments_order_id":
        "payments(order_id)",

    "idx_reviews_order_id":
        "reviews(order_id)",

    "idx_customers_customer_id":
        "customers(customer_id)",

    "idx_customers_unique_id":
        "customers(customer_unique_id)",

    "idx_products_product_id":
        "products(product_id)",

    "idx_sellers_seller_id":
        "sellers(seller_id)"
}


def main():
    if not DB_PATH.exists():
        raise FileNotFoundError(f"Database not found: {DB_PATH}")

    with sqlite3.connect(DB_PATH) as conn:
        print("Creating analytical indexes...\n")

        for index_name, target in INDEXES.items():
            conn.execute(
                f"CREATE INDEX IF NOT EXISTS {index_name} "
                f"ON {target}"
            )
            print(f"Verified: {index_name}")

        conn.execute("ANALYZE")
        conn.commit()

    print("\nDatabase indexing completed successfully.")


if __name__ == "__main__":
    main()