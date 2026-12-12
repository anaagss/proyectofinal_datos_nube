"""Transformación: limpieza por banderas y agregaciones (lógica del notebook)."""
import numpy as np
import pandas as pd

from . import config


def limpiar_mes(df: pd.DataFrame) -> tuple[pd.DataFrame, dict]:
    """Duplicados, fechas y ventana de análisis. Devuelve (viajes, estadísticas)."""
    t = df
    n_fichero = len(t)

    # duplicados por identificador de viaje
    n_dup = int(t.duplicated(subset=["ride_id"]).sum())
    t = t.drop_duplicates(subset=["ride_id"]).copy()

    # texto -> fecha (las inválidas pasan a NaT)
    t["started_at"] = pd.to_datetime(t["started_at"], errors="coerce")
    t["ended_at"] = pd.to_datetime(t["ended_at"], errors="coerce")
    n_fechas_nulas = int(t["started_at"].isna().sum())

    # ventana de análisis
    en_ventana = (t.started_at >= config.INICIO) & (t.started_at < config.FIN_EXCL)
    n_fuera = int((~en_ventana).sum())
    t = t[en_ventana].copy()

    stats = {
        "filas_fichero": n_fichero,
        "duplicados": n_dup,
        "fechas_inicio_nulas": n_fechas_nulas,
        "fuera_ventana": n_fuera,
        "filas_cargadas": len(t),
    }
    return t, stats


def calcular_flags(t: pd.DataFrame) -> pd.DataFrame:
    """Una fila por viaje con su duración y las banderas de limpieza."""
    f = pd.DataFrame({"ride_id": t.ride_id.values})

    # duración en minutos (diferencia de fechas dividida entre un Timedelta de 1 minuto)
    f["dur_min"] = ((t.ended_at - t.started_at) / pd.Timedelta(minutes=1)).values

    f["f_null_time"] = (t.started_at.isna() | t.ended_at.isna()).values
    f["f_dur_nonpos"] = f.dur_min <= 0
    f["f_dur_lt60"] = (f.dur_min > 0) & (f.dur_min < 1)
    f["f_dur_gt24h"] = f.dur_min > 24 * 60

    inicio_ok = t.start_lat.between(config.LAT_MIN, config.LAT_MAX) & t.start_lng.between(
        config.LNG_MIN, config.LNG_MAX
    )
    fin_ok = t.end_lat.between(config.LAT_MIN, config.LAT_MAX) & t.end_lng.between(
        config.LNG_MIN, config.LNG_MAX
    )
    f["f_start_geo_bad"] = (~inicio_ok).values  # incluye nulos: un nulo no está "between"
    f["f_end_geo_bad"] = (~fin_ok).values

    f["f_no_start_station"] = t.start_station_name.isna().values
    f["f_no_end_station"] = t.end_station_name.isna().values

    ini = t.start_station_name.fillna("").str.lower()
    fin = t.end_station_name.fillna("").str.lower()
    patron = "test|repair|charging"
    f["f_service_station"] = (ini.str.contains(patron) | fin.str.contains(patron)).values

    # válido = ninguna de las banderas que excluyen
    f["valido"] = f[config.FLAGS_EXCLUYEN].sum(axis=1) == 0
    return f


def resumen_flags(f: pd.DataFrame) -> dict:
    """Recuento de banderas de un mes (para la tabla etl_log)."""
    cols = config.FLAGS_EXCLUYEN + config.FLAGS_CONSERVAN + ["valido"]
    cuentas = {c: int(f[c].sum()) for c in cols}
    cuentas["total"] = len(f)
    return cuentas


def agregar(t: pd.DataFrame, f: pd.DataFrame, ym: str):
    """Agregaciones de un mes: uso diario, uso horario y flujo de estaciones.

    Cada tabla lleva la columna `mes` (mes del fichero de origen) para poder
    reemplazar un mes entero al repetir la carga.
    """
    # JOIN: viajes + banderas, solo los válidos
    v = t.merge(f[f.valido][["ride_id", "dur_min"]], on="ride_id", how="inner")
    v["fecha"] = v.started_at.dt.normalize()  # fecha sin hora
    v["hora"] = v.started_at.dt.hour

    daily = v.groupby(["fecha", "member_casual", "rideable_type"], as_index=False).agg(
        trips=("ride_id", "count"), dur_min_sum=("dur_min", "sum")
    )
    hourly = v.groupby(["fecha", "hora", "member_casual"], as_index=False).agg(
        trips=("ride_id", "count")
    )

    # flujo de estaciones: salidas (hora de inicio) y llegadas (hora de fin)
    sal = v.dropna(subset=["start_station_id"])
    sal = sal.assign(
        sid=sal.start_station_id,
        hora_s=sal.started_at.dt.hour,
        tipo=np.where(sal.started_at.dt.day_of_week <= 4, "laborable", "finde"),
    )
    salidas = (
        sal.groupby(["sid", "tipo", "hora_s"], as_index=False)
        .agg(departures=("ride_id", "count"))
        .rename(columns={"hora_s": "hora"})
    )

    lle = v.dropna(subset=["end_station_id"])
    lle = lle.assign(
        sid=lle.end_station_id,
        hora_e=lle.ended_at.dt.hour,
        tipo=np.where(lle.ended_at.dt.day_of_week <= 4, "laborable", "finde"),
    )
    llegadas = (
        lle.groupby(["sid", "tipo", "hora_e"], as_index=False)
        .agg(arrivals=("ride_id", "count"))
        .rename(columns={"hora_e": "hora"})
    )

    flow = salidas.merge(llegadas, on=["sid", "tipo", "hora"], how="outer").fillna(0)
    flow["departures"] = flow["departures"].astype(int)
    flow["arrivals"] = flow["arrivals"].astype(int)

    for tabla in (daily, hourly, flow):
        tabla["mes"] = ym
    return daily, hourly, flow
