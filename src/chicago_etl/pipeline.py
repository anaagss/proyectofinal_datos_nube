"""Orquestación de un mes y del clima."""
import logging
from datetime import datetime, timezone

import pandas as pd

from . import config, extract, load, transform

log = logging.getLogger(__name__)


def procesar_mes(ym: str, almacen, engine) -> None:
    # 1) Extracción: el zip original se guarda tal cual en el contenedor de originales
    datos = extract.descargar_zip_mes(ym)
    almacen.guardar_bytes(config.CONTENEDOR_RAW, f"{ym}-divvy-tripdata.zip", datos)
    df = extract.leer_csv_del_zip(datos)
    del datos

    # 2) Staging: copia del mes en Parquet
    almacen.guardar_parquet(config.CONTENEDOR_STAGING, f"raw_{ym}.parquet", df)

    # 3) Transformación y limpieza
    t, stats = transform.limpiar_mes(df)
    del df
    f = transform.calcular_flags(t)
    almacen.guardar_parquet(config.CONTENEDOR_STAGING, f"trips_{ym}.parquet", t)
    almacen.guardar_parquet(config.CONTENEDOR_STAGING, f"flags_{ym}.parquet", f)

    daily, hourly, flow = transform.agregar(t, f, ym)
    fila_log = {"mes": ym, **stats, **transform.resumen_flags(f),
                "cargado_en": datetime.now(timezone.utc)}
    etl_log = pd.DataFrame([fila_log])
    log.info("[%s] %d filas en fichero -> %d en ventana -> %d válidos",
             ym, stats["filas_fichero"], stats["filas_cargadas"], fila_log["valido"])

    # 4) Carga en PostgreSQL: los viajes sin manipular (la limpieza se aplica en la BBDD,
    #    con las vistas trip_flags / trips_validos) y las agregaciones de los viajes válidos
    if engine is not None:
        viajes = t.assign(mes=ym)[config.COLUMNAS + ["mes"]]
        load.cargar_mes(engine, ym, {
            "trips": viajes,
            "daily_usage": daily,
            "hourly_usage": hourly,
            "station_flow": flow,
            "etl_log": etl_log,
        })


def procesar_clima(almacen, engine) -> None:
    clima = extract.descargar_clima()
    for nombre, df in clima.items():
        almacen.guardar_bytes(config.CONTENEDOR_RAW, f"{nombre}.csv",
                              df.to_csv(index=False).encode("utf-8"))
    if engine is not None:
        load.cargar_clima(engine, {n: df.assign(date=pd.to_datetime(df["date"]))
                                   for n, df in clima.items()})