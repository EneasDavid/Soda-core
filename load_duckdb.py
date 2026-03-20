"""Prepara o DuckDB local para a demo ISO 19157."""

from pathlib import Path

import duckdb
import sqlparse


project_root = Path(__file__).resolve().parent
database_path = project_root / "data" / "ferrovias_iso19157.duckdb"
sql_path = project_root / "load_demo.sql"

sql_text = sql_path.read_text(encoding="utf-8")
connection = duckdb.connect(str(database_path))

try:
    statements = [statement.strip() for statement in sqlparse.split(sql_text) if statement.strip()]
    for index, statement in enumerate(statements, start=1):
        print(f"[load] executando comando {index}/{len(statements)}")
        connection.execute(statement)

    print(f"[load] railways_al={connection.execute('SELECT COUNT(*) FROM railways_al').fetchone()[0]}")
    print(f"[load] stations_reference={connection.execute('SELECT COUNT(*) FROM stations_reference').fetchone()[0]}")
    print(f"[load] banco pronto em {database_path}")
finally:
    connection.close()
