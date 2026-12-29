from pathlib import Path
import sqlite3

import pytest

ROOT = Path(__file__).resolve().parents[1]
DB_PATH = ROOT / "data" / "processed" / "olist.db"


@pytest.fixture
def conn():
    assert DB_PATH.exists(), f"Database missing: {DB_PATH}"
    with sqlite3.connect(DB_PATH) as connection:
        yield connection


def test_database_connection(conn):
    assert conn.execute("SELECT 1").fetchone() == (1,)


def test_delivered_order_count(conn):
    count = conn.execute("""
        SELECT COUNT(*)
        FROM orders
        WHERE order_status = 'delivered'
    """).fetchone()[0]

    assert count == 96478


def test_order_id_uniqueness(conn):
    total, unique_count = conn.execute("""
        SELECT COUNT(*), COUNT(DISTINCT order_id)
        FROM orders
    """).fetchone()

    assert total == unique_count


def test_merchandise_revenue(conn):
    revenue = conn.execute("""
        SELECT SUM(i.price)
        FROM order_items i
        JOIN orders o ON i.order_id = o.order_id
        WHERE o.order_status = 'delivered'
    """).fetchone()[0]

    assert revenue == pytest.approx(
        13221498.11, abs=0.01
    )


def test_no_orphan_order_items(conn):
    count = conn.execute("""
        SELECT COUNT(*)
        FROM order_items i
        LEFT JOIN orders o ON i.order_id = o.order_id
        WHERE o.order_id IS NULL
    """).fetchone()[0]

    assert count == 0


def test_valid_review_scores(conn):
    count = conn.execute("""
        SELECT COUNT(*)
        FROM reviews
        WHERE review_score IS NULL
           OR review_score NOT BETWEEN 1 AND 5
    """).fetchone()[0]

    assert count == 0