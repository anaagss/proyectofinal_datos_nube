import pandas as pd

from chicago_etl import transform


def _viaje(ride_id, ini, fin, **kw):
    base = dict(
        ride_id=ride_id, rideable_type="classic_bike",
        started_at=ini, ended_at=fin,
        start_station_name="Clark St", start_station_id="A1",
        end_station_name="Wells St", end_station_id="B2",
        start_lat=41.88, start_lng=-87.63, end_lat=41.89, end_lng=-87.64,
        member_casual="member",
    )
    base.update(kw)
    return base


def _df():
    return pd.DataFrame([
        _viaje("ok1", "2025-01-06 08:00:00", "2025-01-06 08:20:00"),           # válido (lunes)
        _viaje("ok1", "2025-01-06 08:00:00", "2025-01-06 08:20:00"),           # duplicado
        _viaje("neg", "2025-01-07 08:00:00", "2025-01-07 07:00:00"),           # duración <= 0
        _viaje("corto", "2025-01-07 09:00:00", "2025-01-07 09:00:30"),         # < 1 min
        _viaje("largo", "2025-01-08 09:00:00", "2025-01-10 09:30:00"),         # > 24 h
        _viaje("geo", "2025-01-08 10:00:00", "2025-01-08 10:10:00", start_lat=0.0),
        _viaje("svc", "2025-01-08 11:00:00", "2025-01-08 11:10:00",
               end_station_name="Pawel Bialowas - Test Station"),
        _viaje("fuera", "2024-12-31 23:00:00", "2025-01-01 00:10:00"),         # fuera de ventana
        _viaje("sinest", "2025-01-11 12:00:00", "2025-01-11 12:15:00",         # sábado, sin estación
               start_station_name=None, start_station_id=None, rideable_type="electric_bike",
               member_casual="casual"),
    ])


def test_limpieza_cuenta_duplicados_y_ventana():
    t, stats = transform.limpiar_mes(_df())
    assert stats["filas_fichero"] == 9
    assert stats["duplicados"] == 1
    assert stats["fuera_ventana"] == 1
    assert stats["filas_cargadas"] == 7


def test_banderas_y_validos():
    t, _ = transform.limpiar_mes(_df())
    f = transform.calcular_flags(t).set_index("ride_id")
    assert f.loc["neg", "f_dur_nonpos"]
    assert f.loc["corto", "f_dur_lt60"]
    assert f.loc["largo", "f_dur_gt24h"]
    assert f.loc["geo", "f_start_geo_bad"]
    assert f.loc["svc", "f_service_station"]
    assert f.loc["sinest", "f_no_start_station"] and f.loc["sinest", "valido"]  # se conserva
    assert set(f.index[f.valido]) == {"ok1", "sinest"}
    assert transform.resumen_flags(f.reset_index())["valido"] == 2


def test_agregaciones_solo_viajes_validos():
    t, _ = transform.limpiar_mes(_df())
    f = transform.calcular_flags(t)
    daily, hourly, flow = transform.agregar(t, f, "202501")
    assert daily.trips.sum() == 2 and hourly.trips.sum() == 2
    assert (daily.mes == "202501").all() and (flow.mes == "202501").all()
    # "ok1" salió de A1 y llegó a B2 un lunes (laborable) a las 8h
    fila = flow[(flow.sid == "A1") & (flow.tipo == "laborable") & (flow.hora == 8)]
    assert fila.departures.iloc[0] == 1
    assert flow.departures.dtype.kind == "i" and flow.arrivals.dtype.kind == "i"
