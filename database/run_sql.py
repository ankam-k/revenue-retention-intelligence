from pathlib import Path
import argparse
import sqlite3

import pandas as pd


ROOT_DIR = Path(__file__).resolve().parents[1]
DB_PATH = ROOT_DIR / "data" / "processed" / "olist.db"


def execute_sql_file(sql_path: Path) -> None:
    if not DB_PATH.exists():
        raise FileNotFoundError(
            f"Database not found: {DB_PATH}. "
            "Run database/load_data.py first."
        )

    if not sql_path.is_file():
        raise FileNotFoundError(
            f"SQL file not found: {sql_path}"
        )

    sql_text = sql_path.read_text(encoding="utf-8")

    with sqlite3.connect(DB_PATH) as connection:
        statement = ""

        for line in sql_text.splitlines(keepends=True):
            statement += line

            if sqlite3.complete_statement(statement):
                query = statement.strip()
                statement = ""

                if not query or not any(
                    line.strip()
                    and not line.lstrip().startswith("--")
                    for line in query.splitlines()
                ):
                    continue

                result = pd.read_sql_query(
                    query,
                    connection
                )

                print("\n" + "=" * 70)
                print(result.to_string(index=False))

        if statement.strip():
            raise ValueError(
                "Incomplete SQL statement. "
                "Check for a missing semicolon."
            )


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Execute SQL queries on the Olist database"
    )

    parser.add_argument("sql_file", type=Path)

    args = parser.parse_args()

    sql_path = args.sql_file

    if not sql_path.is_absolute():
        sql_path = ROOT_DIR / sql_path

    execute_sql_file(sql_path)


if __name__ == "__main__":
    main()