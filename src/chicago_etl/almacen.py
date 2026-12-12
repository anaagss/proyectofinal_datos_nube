"""Dónde se guardan los ficheros originales e intermedios.

- Con STORAGE_ACCOUNT_NAME definida: Azure Blob Storage, autenticando con la
  identidad gestionada de la VM (AZURE_CLIENT_ID). Sin claves de la cuenta.
- Sin ella: carpeta local (útil para probar en el portátil).
"""
import io
import logging
import os
from pathlib import Path

import pandas as pd

from . import config

log = logging.getLogger(__name__)


class AlmacenLocal:
    def __init__(self, base: str):
        self.base = Path(base)

    def guardar_bytes(self, contenedor: str, nombre: str, datos: bytes) -> None:
        ruta = self.base / contenedor / nombre
        ruta.parent.mkdir(parents=True, exist_ok=True)
        ruta.write_bytes(datos)

    def guardar_parquet(self, contenedor: str, nombre: str, df: pd.DataFrame) -> None:
        ruta = self.base / contenedor / nombre
        ruta.parent.mkdir(parents=True, exist_ok=True)
        df.to_parquet(ruta, index=False)


class AlmacenBlob:
    def __init__(self, cuenta: str, client_id: str | None = None):
        # Importación diferida: en local no hace falta tener las librerías de Azure activas.
        from azure.identity import DefaultAzureCredential
        from azure.storage.blob import BlobServiceClient

        credencial = DefaultAzureCredential(managed_identity_client_id=client_id)
        self._svc = BlobServiceClient(
            account_url=f"https://{cuenta}.blob.core.windows.net",
            credential=credencial,
        )

    def guardar_bytes(self, contenedor: str, nombre: str, datos: bytes) -> None:
        self._svc.get_blob_client(contenedor, nombre).upload_blob(datos, overwrite=True)

    def guardar_parquet(self, contenedor: str, nombre: str, df: pd.DataFrame) -> None:
        buf = io.BytesIO()
        df.to_parquet(buf, index=False)
        self.guardar_bytes(contenedor, nombre, buf.getvalue())


def crear_almacen():
    cuenta = os.getenv("STORAGE_ACCOUNT_NAME")
    if cuenta:
        log.info("Almacenamiento: Blob Storage (%s)", cuenta)
        return AlmacenBlob(cuenta, os.getenv("AZURE_CLIENT_ID"))
    log.warning("STORAGE_ACCOUNT_NAME no definida: se guardan los ficheros en ./%s", config.DIR_DATOS)
    return AlmacenLocal(config.DIR_DATOS)
