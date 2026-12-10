"""Execute the MySQL 8.0 SQL pipeline (sql/01..05) using credentials from .env."""

from pathlib import Path
import os
import subprocess
import sys


PROJECT_ROOT = Path(r"F:\data science\ecommerce-intelligence-hub")
SQL_DIR = PROJECT_ROOT / "sql"
DEFAULT_MYSQL_BIN = r"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"

SQL_SCRIPTS = [
    "01_create_raw_schema.sql",
    "02_load_raw_data.sql",
    "03_clean_and_model.sql",
    "04_sales_product_analysis.sql",
    "05_customer_rfm_analysis.sql",
]


def load_env_file(env_path: Path) -> dict[str, str]:
    """Parse simple KEY=VALUE pairs from a local .env file without external dependencies."""
    values: dict[str, str] = {}
    if not env_path.exists():
        return values
    for raw_line in env_path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, val = line.split("=", 1)
        values[key.strip()] = val.strip().strip('"').strip("'")
    return values


def run_sql_file(mysql_bin: str, host: str, port: str, user: str, env: dict[str, str], sql_path: Path) -> None:
    """Run a single SQL file through mysql.exe with --local-infile=1."""
    cmd = [
        mysql_bin,
        f"--host={host}",
        f"--port={port}",
        f"--user={user}",
        "--local-infile=1",
        "--table",
    ]
    print(f"Running {sql_path.name} ...")
    with sql_path.open("rb") as handle:
        result = subprocess.run(cmd, stdin=handle, env=env, capture_output=True)
    if result.stdout:
        print(result.stdout.decode("utf-8", errors="replace"))
    if result.returncode != 0:
        err = result.stderr.decode("utf-8", errors="replace")
        raise RuntimeError(f"Failed on {sql_path.name} (exit {result.returncode}):\n{err}")


def main() -> int:
    file_env = load_env_file(PROJECT_ROOT / ".env")
    host = os.environ.get("MYSQL_HOST", file_env.get("MYSQL_HOST", "localhost"))
    port = os.environ.get("MYSQL_PORT", file_env.get("MYSQL_PORT", "3306"))
    user = os.environ.get("MYSQL_USER", file_env.get("MYSQL_USER", "root"))
    password = os.environ.get("MYSQL_PASSWORD", file_env.get("MYSQL_PASSWORD", ""))
    mysql_bin = os.environ.get("MYSQL_BIN", file_env.get("MYSQL_BIN", DEFAULT_MYSQL_BIN))

    if not password or password == "your_mysql_password_here":
        print("Set MYSQL_PASSWORD in .env (copied from .env.example) or environment before running.", file=sys.stderr)
        return 1
    if not Path(mysql_bin).exists():
        print(f"MySQL client not found at: {mysql_bin}", file=sys.stderr)
        return 1

    child_env = os.environ.copy()
    child_env["MYSQL_PWD"] = password

    for script_name in SQL_SCRIPTS:
        run_sql_file(mysql_bin, host, port, user, child_env, SQL_DIR / script_name)

    print("MySQL pipeline completed successfully.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
