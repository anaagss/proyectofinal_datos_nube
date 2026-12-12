"""Carga en PostgreSQL. La conexión sale solo de variables de entorno."""
import io
import logging
import os
from importlib.resources import files

import pandas as pd
from sqlalchemy import create_engine, inspect, text
from sqlalchemy.engine import URL, Engine

log = logging.getLogger(__name__)

# Tablas que se cargan con COPY (muchas filas); el resto usa to_sql.
TABLAS_COPY = {"trips"}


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


def crear_esquema(engine: Engine) -> None:
    """Crea tablas con clave primaria y las vistas de limpieza (idempotente)."""
    if engine.dialect.name != "postgresql":
        return  # en las pruebas con SQLite se usa to_sql
    sql = files("chicago_etl").joinpath("schema.sql").read_text(encoding="utf-8")
    with engine.begin() as conn:
        conn.exec_driver_sql(sql)
    log.info("Esquema de PostgreSQL listo (tablas, claves y vistas)")


def _copy(conn, tabla: str, df: pd.DataFrame) -> None:
    """COPY de PostgreSQL: mucho más rápido que INSERT para cientos de miles de filas."""
    buf = io.StringIO()
    df.to_csv(buf, index=False, header=False)  # los nulos salen como campo vacío = NULL
    buf.seek(0)
    columnas = ", ".join(f'"{c}"' for c in df.columns)
    with conn.connection.cursor() as cur:
        cur.copy_expert(f'COPY "{tabla}" ({columnas}) FROM STDIN WITH (FORMAT csv)', buf)

def _copy_trips(conn, df: pd.DataFrame) -> int:
    """COPY a una tabla temporal y paso a trips ignorando los ride_id que ya existen.

    Divvy repite en el fichero de un mes algunos viajes del mes vecino; con la clave
    primaria, un solo repetido tumbaba el mes entero. Devuelve las filas insertadas.
    """
    conn.exec_driver_sql(
        "CREATE TEMP TABLE trips_tmp (LIKE trips INCLUDING DEFAULTS) ON COMMIT DROP"
    )
    _copy(conn, "trips_tmp", df)
    columnas = ", ".join(f'"{c}"' for c in df.columns)
    res = conn.exec_driver_sql(
        f"INSERT INTO trips ({columnas}) SELECT {columnas} FROM trips_tmp "
        "ON CONFLICT (ride_id) DO NOTHING"
    )
    omitidos = len(df) - res.rowcount
    if omitidos:
        log.warning("trips: %d viajes ya existentes en otros meses, omitidos", omitidos)
    return res.rowcount

def _reemplazar_mes(conn, tabla: str, df: pd.DataFrame, ym: str) -> None:
    """Borra el mes (si la tabla ya existe) y lo vuelve a insertar: se puede repetir sin duplicar."""
    if inspect(conn).has_table(tabla):
        conn.execute(text(f'DELETE FROM "{tabla}" WHERE mes = :mes'), {"mes": ym})
    if tabla in TABLAS_COPY and conn.dialect.name == "postgresql":
        _copy_trips(conn, df)
    else:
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
            if conn.dialect.name == "postgresql":
                conn.exec_driver_sql(f'ALTER TABLE "{nombre}" ADD PRIMARY KEY ("date")')
            log.info("%s: %d filas", nombre, len(df))