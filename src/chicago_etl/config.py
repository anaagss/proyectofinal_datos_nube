"""Configuración de la ETL.

Nada sensible vive aquí: las credenciales llegan por variables de entorno
(las pasa el cloud-init de la VM al contenedor).
"""
import os

import pandas as pd

URL_BASE = "https://divvy-tripdata.s3.amazonaws.com"
URL_CLIMA = "https://archive-api.open-meteo.com/v1/archive"
LAT, LON = 41.8781, -87.6298  # Chicago (para la API del clima)

# Ventana de análisis: INICIO inclusive, FIN_EXCL es el primer día que queda fuera.
INICIO = os.getenv("ETL_INICIO", "2025-01-01")
FIN_EXCL = os.getenv("ETL_FIN_EXCL", "2026-07-01")
FIN_INCL = (pd.Timestamp(FIN_EXCL) - pd.Timedelta(days=1)).strftime("%Y-%m-%d")

# "Caja" geográfica de Chicago para detectar coordenadas imposibles
LAT_MIN, LAT_MAX = 41.60, 42.10
LNG_MIN, LNG_MAX = -87.95, -87.50

COLUMNAS = [
    "ride_id", "rideable_type", "started_at", "ended_at",
    "start_station_name", "start_station_id", "end_station_name", "end_station_id",
    "start_lat", "start_lng", "end_lat", "end_lng", "member_casual",
]

VARIABLES_CLIMA = (
    "temperature_2m_max,temperature_2m_min,temperature_2m_mean,"
    "precipitation_sum,snowfall_sum,wind_speed_10m_max"
)
# Ventana de análisis + histórico 2015-2024 (sirve para simular el clima de H2-2026)
PETICIONES_CLIMA = {
    "weather_window": (INICIO, FIN_INCL),
    "weather_history": ("2015-01-01", "2024-12-31"),
}

# Banderas de limpieza
FLAGS_EXCLUYEN = [
    "f_null_time", "f_dur_nonpos", "f_dur_lt60", "f_dur_gt24h",
    "f_start_geo_bad", "f_service_station",
]
FLAGS_CONSERVAN = ["f_no_start_station", "f_no_end_station", "f_end_geo_bad"]

# Contenedores Blob (los crea Terraform; los nombres deben coincidir con el módulo storage)
CONTENEDOR_RAW = os.getenv("BLOB_CONTAINER_RAW", "raw")
CONTENEDOR_STAGING = os.getenv("BLOB_CONTAINER_STAGING", "staging")

# Solo para ejecución local, cuando no hay cuenta de almacenamiento
DIR_DATOS = os.getenv("ETL_DATA_DIR", "data")


def lista_meses() -> list[str]:
    """Meses de la ventana en formato AAAAMM: 202501, 202502, ..."""
    meses = pd.period_range(INICIO, pd.Timestamp(FIN_EXCL) - pd.Timedelta(days=1), freq="M")
    return [p.strftime("%Y%m") for p in meses]
