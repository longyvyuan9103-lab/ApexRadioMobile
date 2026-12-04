"""Read-only F1DB schema inspection. Never modifies the database."""
from __future__ import annotations

import json
import sqlite3
import sys
from pathlib import Path


def quote_identifier(value: str) -> str:
    return '"' + value.replace('"', '""') + '"'


def main() -> None:
    database = Path(sys.argv[1]).resolve()
    output = Path(sys.argv[2]).resolve()
    connection = sqlite3.connect(f"{database.as_uri()}?mode=ro", uri=True)
    try:
        connection.execute("PRAGMA query_only = ON")
        tables = [
            row[0]
            for row in connection.execute(
                "SELECT name FROM sqlite_master "
                "WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name"
            )
        ]
        schema = {
            "database": str(database),
            "sqlite_version": sqlite3.sqlite_version,
            "integrity_check": connection.execute("PRAGMA integrity_check").fetchall(),
            "tables": {
                table: [
                    {
                        "name": row[1],
                        "type": row[2],
                        "not_null": bool(row[3]),
                        "primary_key_position": row[5],
                    }
                    for row in connection.execute(
                        f"PRAGMA table_info({quote_identifier(table)})"
                    )
                ]
                for table in tables
            },
        }
    finally:
        connection.close()
    output.write_text(json.dumps(schema, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"tables={len(tables)}")
    print(f"integrity_check={schema['integrity_check']}")
    print(f"output={output}")


if __name__ == "__main__":
    main()
