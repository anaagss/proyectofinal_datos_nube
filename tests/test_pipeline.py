import io
import zipfile

import pandas as pd
from sqlalchemy import create_engine, text

from chicago_etl import almacen, cli, extract, pipeline
from tests.test_transform import _df


def _zip_con_csv() -> bytes:
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        z.writestr("__MACOSX/._basura.csv", "x")
        z.writestr("202501-divvy-tripdata.csv", _df().to_csv(index=False))
    return buf.getvalue()


def test_mes_completo_es_idempotente(tmp_path, monkeypatch):
    monkeypatch.setattr(extract, "descargar_zip_mes", lambda ym: _zip_con_csv())
    alm = almacen.AlmacenLocal(str(tmp_path))
    engine = create_engine("sqlite://")

    pipeline.procesar_mes("202501", alm, engine)
    pipeline.procesar_mes("202501", alm, engine)  # repetir no debe duplicar filas

    with engine.connect() as c:
        assert c.execute(text("SELECT COUNT(*) FROM etl_log")).scalar() == 1
        assert c.execute(text("SELECT SUM(trips) FROM daily_usage")).scalar() == 2
        assert c.execute(text("SELECT valido FROM etl_log")).scalar() == 2
        # la tabla de viajes guarda todos los viajes de la ventana (sin duplicados), también los no válidos
        assert c.execute(text("SELECT COUNT(*) FROM trips")).scalar() == 7
        assert c.execute(text("SELECT COUNT(DISTINCT ride_id) FROM trips")).scalar() == 7
    assert (tmp_path / "raw" / "202501-divvy-tripdata.zip").exists()
    assert (tmp_path / "staging" / "trips_202501.parquet").exists()


def test_cli_valida_meses_y_argumentos(capsys):
    for argv in ([], ["--mes", "2025-01"], ["--mes", "209901"]):
        try:
            cli.main(argv)
        except SystemExit as e:
            assert e.code == 2
        else:
            raise AssertionError(f"debería fallar con {argv}")