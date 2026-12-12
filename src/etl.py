import os
import logging
from pathlib import Path
from urllib.parse import quote_plus

import nbformat
from nbclient import NotebookClient
import pandas as pd

from azure.identity import DefaultAzureCredential
from azure.storage.blob import BlobServiceClient
from sqlalchemy import create_engine, URL

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s"
)

BASE = Path("/app")
NOTEBOOK = BASE / "notebooks" / "divvy.ipynb"
WORK = BASE / "work"


def execute_notebook():
    logging.info("Iniciando ejecución del notebook Divvy")

    WORK.mkdir(parents=True, exist_ok=True)

    notebook = nbformat.read(NOTEBOOK, as_version=4)

    client = NotebookClient(
        notebook,
        timeout=3600,
        kernel_name="python3",
        allow_errors=False
    )

    client.execute(cwd=str(WORK))

    nbformat.write(notebook, WORK / "divvy_executed.ipynb")

    logging.info("Notebook ejecutado correctamente")


def upload_to_blob():
    account = os.environ["STORAGE_ACCOUNT_NAME"]
    credential = DefaultAzureCredential()

    service = BlobServiceClient(
        account_url=f"https://{account}.blob.core.windows.net",
        credential=credential
    )

    containers = {
        "raw": "raw",
        "intermediate": "intermediate"
    }

    for filename in WORK.iterdir():
        if not filename.is_file():
            continue

        container = (
            containers["raw"]
            if filename.name.startswith("raw_")
            else containers["intermediate"]
        )

        blob = service.get_blob_client(
            container=container,
            blob=filename.name
        )

        with filename.open("rb") as file:
            blob.upload_blob(file, overwrite=True)

        logging.info("Subido: %s/%s", container, filename.name)

    credential.close()


def load_postgres():
    url = URL.create(
        "postgresql+psycopg",
        username=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        host=os.environ["POSTGRES_HOST"],
        port=5432,
        database=os.environ["POSTGRES_DB"],
        query={"sslmode": os.getenv("POSTGRES_SSLMODE", "require")}
    )

    engine = create_engine(url)

    tables = [
        "daily_usage",
        "hourly_usage",
        "station_flow"
    ]

    for table in tables:
        path = WORK / f"{table}.parquet"

        if not path.exists():
            raise FileNotFoundError(f"No existe {path}")

        df = pd.read_parquet(path)

        df.to_sql(
            table,
            engine,
            if_exists="replace",
            index=False,
            chunksize=5000,
            method="multi"
        )

        logging.info(
            "PostgreSQL: tabla %s cargada (%s filas)",
            table,
            len(df)
        )

    engine.dispose()


def main():
    required = [
        "STORAGE_ACCOUNT_NAME",
        "POSTGRES_HOST",
        "POSTGRES_DB",
        "POSTGRES_USER",
        "POSTGRES_PASSWORD"
    ]

    missing = [v for v in required if not os.getenv(v)]

    if missing:
        raise RuntimeError(
            "Faltan variables de entorno: " + ", ".join(missing)
        )

    execute_notebook()
    upload_to_blob()
    load_postgres()

    logging.info("ETL FINALIZADA CORRECTAMENTE")


if __name__ == "__main__":
    main()
