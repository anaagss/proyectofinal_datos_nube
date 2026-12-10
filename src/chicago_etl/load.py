"""Carga en PostgreSQL. La conexión sale solo de variables de entorno."""
import logging
import os

import pandas as pd
from sqlalchemy import create_engine, inspect, text
from sqlalchemy.engine import URL, Engine

log = logging.getLogger(__name__)


def crear_engine() -> Engine | None:
    host = os.getenv("POSTGRES_HOST")
    if not host:
        log.warning("POSTGRES_HOST no definida: se omite la carga en PostgreSQL")
        return None
    url = URL.create(
        "postgresql+psycopg2",
        username=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        host=host,
        port=int(os.getenv("POSTGRES_PORT", "5432")),
        database=os.environ["POSTGRES_DB"],
        query={"sslmode": os.getenv("POSTGRES_SSLMODE", "require")},
    )
    return create_engine(url, pool_pre_ping=True)


def _reemplazar_mes(conn, tabla: str, df: pd.DataFrame, ym: str) -> None:
    """Borra el mes (si la tabla ya existe) y lo vuelve a insertar: se puede repetir sin duplicar."""
    if inspect(conn).has_table(tabla):
        conn.execute(text(f'DELETE FROM "{tabla}" WHERE mes = :mes'), {"mes": ym})
    df.to_sql(tabla, conn, if_exists="append", index=False, chunksize=5000, method="multi")


def cargar_mes(engine: Engine, ym: str, tablas: dict[str, pd.DataFrame]) -> None:
    # Todo el mes en una sola transacción: o entra completo o no entra nada.
    with engine.begin() as conn:
        for nombre, df in tablas.items():
            _reemplazar_mes(conn, nombre, df, ym)
            log.info("[%s] %s: %d filas", ym, nombre, len(df))


def cargar_clima(engine: Engine, clima: dict[str, pd.DataFrame]) -> None:
    with engine.begin() as conn:
        for nombre, df in clima.items():
            df.to_sql(nombre, conn, if_exists="replace", index=False)
            log.info("%s: %d filas", nombre, len(df))
