"""Punto de entrada: `uv run etl --mes 202501`."""
import argparse
import logging
import re
import sys

from . import almacen, config, load, pipeline


def _parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="etl",
        description="ETL de viajes Divvy (Chicago) y clima: Blob Storage y PostgreSQL.",
    )
    p.add_argument("--mes", nargs="+", metavar="AAAAMM",
                   help="uno o más meses a procesar, p. ej. --mes 202501 202502")
    p.add_argument("--todos", action="store_true",
                   help=f"procesa todos los meses de la ventana ({config.INICIO} a {config.FIN_INCL}) y el clima")
    p.add_argument("--clima", action="store_true",
                   help="descarga y carga también el clima (ya incluido con --todos)")
    return p


def main(argv=None) -> int:
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    logging.getLogger("azure").setLevel(logging.WARNING)
    log = logging.getLogger("etl")
    parser = _parser()
    args = parser.parse_args(argv)

    if not (args.mes or args.todos or args.clima):
        parser.error("indica --mes AAAAMM, --todos o --clima")

    validos = config.lista_meses()
    meses = validos if args.todos else (args.mes or [])
    for ym in meses:
        if not re.fullmatch(r"\d{6}", ym) or ym not in validos:
            parser.error(f"mes no válido o fuera de la ventana: {ym} (válidos: {validos[0]} a {validos[-1]})")

    alm = almacen.crear_almacen()
    engine = load.crear_engine()
    if engine is not None:
        load.crear_esquema(engine)

    fallos = []
    for ym in meses:
        try:
            log.info("=== Mes %s ===", ym)
            pipeline.procesar_mes(ym, alm, engine)
        except Exception:
            log.exception("Fallo procesando %s", ym)
            fallos.append(ym)

    if args.todos or args.clima:
        try:
            log.info("=== Clima ===")
            pipeline.procesar_clima(alm, engine)
        except Exception:
            log.exception("Fallo procesando el clima")
            fallos.append("clima")

    if fallos:
        log.error("Terminó con errores en: %s", ", ".join(fallos))
        return 1
    log.info("ETL terminada correctamente")
    return 0


if __name__ == "__main__":
    sys.exit(main())