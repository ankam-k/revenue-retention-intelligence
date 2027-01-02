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


def test_repeat_purchase_funnel(conn):
    sql_path = ROOT / "sql" / "12_repeat_purchase_funnel.sql"

    assert sql_path.exists(), "Repeat purchase SQL file missing"

    query = sql_path.read_text(encoding="utf-8-sig")
    rows = conn.execute(query).fetchall()

    assert len(rows) == 3

    # Stage 1: At least one delivered purchase
    assert rows[0][2] == 93358

    # Stage 2: At least two delivered purchases
    assert rows[1][2] == 2801

    # Stage 3: At least three delivered purchases
    assert rows[2][2] == 228


def test_repeat_purchase_funnel_consistency(conn):
    query = (
        ROOT / "sql" / "12_repeat_purchase_funnel.sql"
    ).read_text(encoding="utf-8-sig")

    rows = conn.execute(query).fetchall()

    counts = [row[2] for row in rows]

    assert counts[0] >= counts[1] >= counts[2]

    for row in rows[1:]:
        assert 0 <= row[3] <= 100
        assert 0 <= row[4] <= 100

    assert rows[1][3] == pytest.approx(3.00, abs=0.01)
    assert rows[2][3] == pytest.approx(8.14, abs=0.01)
    assert rows[2][4] == pytest.approx(0.24, abs=0.01)
