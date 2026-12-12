"""Extracción: viajes Divvy (zip mensual) y clima diario (Open-Meteo)."""
import io
import logging
import time
import zipfile

import pandas as pd
import requests

from . import config

log = logging.getLogger(__name__)


def _get(url: str, **kwargs) -> requests.Response:
    """GET con reintentos: las descargas largas fallan de vez en cuando."""
    for intento in range(1, 4):
        try:
            r = requests.get(url, timeout=(10, 300), **kwargs)
            r.raise_for_status()
            return r
        except requests.RequestException as e:
            if intento == 3:
                raise
            log.warning("Fallo al descargar (%s); reintento %d/3", e, intento)
            time.sleep(5 * intento)
    raise RuntimeError("inalcanzable")


def descargar_zip_mes(ym: str) -> bytes:
    url = f"{config.URL_BASE}/{ym}-divvy-tripdata.zip"
    log.info("Descargando %s", url)
    return _get(url).content


def leer_csv_del_zip(datos: bytes) -> pd.DataFrame:
    z = zipfile.ZipFile(io.BytesIO(datos))
    # Se busca el CSV dentro del zip, ignorando la carpeta basura __MACOSX
    csvs = [n for n in z.namelist() if n.endswith(".csv") and not n.startswith("__MACOSX")]
    if not csvs:
        raise ValueError("El zip no contiene ningún CSV")
    log.info("Fichero dentro del zip: %s", csvs[0])
    cabecera = pd.read_csv(z.open(csvs[0]), nrows=0).columns
    faltan = set(config.COLUMNAS) - set(cabecera)
    if faltan:
        raise ValueError(f"{csvs[0]}: faltan columnas {sorted(faltan)}")
    sobran = set(cabecera) - set(config.COLUMNAS)
    if sobran:
        log.warning("%s: columnas nuevas que se ignoran: %s", csvs[0], sorted(sobran))
    return pd.read_csv(
        z.open(csvs[0]),
        usecols=config.COLUMNAS,
        dtype={"start_station_id": str, "end_station_id": str},
    )


def descargar_clima() -> dict[str, pd.DataFrame]:
    """Devuelve {nombre: DataFrame} con el clima diario de cada petición."""
    resultado = {}
    for nombre, (inicio, fin) in config.PETICIONES_CLIMA.items():
        r = _get(
            config.URL_CLIMA,
            params={
                "latitude": config.LAT, "longitude": config.LON,
                "start_date": inicio, "end_date": fin,
                "daily": config.VARIABLES_CLIMA, "timezone": "America/Chicago",
            },
        )
        clima = pd.DataFrame(r.json()["daily"]).rename(columns={"time": "date"})
        log.info("Clima %s: %d días", nombre, len(clima))
        resultado[nombre] = clima
    return resultado
