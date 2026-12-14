# Proyecto cloud: ETL de bicicleta compartida de Chicago

Proyecto final conjunto de *Infraestructuras y Servicios en la Nube* y *Fundamentos de la ciencia de datos*. La ETL de viajes de bicicleta compartida de Chicago se ejecuta en Azure, dentro de un contenedor, y carga los datos en un PostgreSQL gestionado. Toda la infraestructura está escrita con Terraform y se despliega con GitHub Actions.


<!-- demo --> ksjhjhrfb
## Arquitectura
Recursos principales (todos en la región `denmarkeast`):

- Red virtual con una subred y un NSG (módulo `network`).
- Máquina virtual Linux que ejecuta la ETL en un contenedor (módulo `compute`).
- Azure Container Registry con la imagen de la ETL (módulo `registry`).
- Cuenta de almacenamiento con contenedores Blob para originales e intermedios (módulo `storage`).
- Key Vault con la contraseña de PostgreSQL (módulo `keyvault`).
- PostgreSQL Flexible Server, base de datos del proyecto (módulo `database`).
- Estado remoto de Terraform en una cuenta de almacenamiento aparte (`terraform/bootstrap/`).

```
GitHub (repo + Actions) ──publica imagen──▶ Azure Container Registry
        │                                           │
        │ terraform apply                           │ docker pull (identidad gestionada, AcrPull)
        ▼                                           ▼
┌─────────────────── Azure (suscripción de Ana García) ───────────────────────────┐
│  VNet + NSG                                                                     │
│  ┌───────────────────────────────┐   lee secreto    ┌───────────────┐           │
│  │ Máquina virtual Linux         │ ───────────────▶ │  Key Vault    │           │
│  │ ETL dentro de un contenedor   │  (identidad,     │ (pass de BBDD)│           │
│  └───────┬───────────────┬───────┘   Secrets User)  └───────────────┘           │
│          │ ficheros      │ carga (SSL)                                          │
│          ▼               ▼                                                      │
│   Blob Storage     PostgreSQL Flexible ◀── SSL ── portátiles del grupo          │
└─────────────────────────────────────────────────────────────────────────────────┘
```

### Recursos

| Recurso | Qué hace | Módulo Terraform |
|---|---|---|
| Red virtual + subred + NSG | Red de la máquina virtual. El NSG solo deja entrar SSH (22) desde `allowed_ips`. | `modules/network` |
| Máquina virtual Linux | Ejecuta la ETL en un contenedor. IP pública estática. Su `cloud-init` instala Docker y Azure CLI. | `modules/compute` |
| Container Registry | Guarda la imagen de la ETL. Usuario administrador desactivado. | `modules/registry` |
| Storage Account (Blob) | Contenedores `raw` y `staging`. Sin acceso anónimo. | `modules/storage` |
| Key Vault | Contraseña de PostgreSQL. Permisos por RBAC. | `modules/keyvault` |
| PostgreSQL Flexible | Base de datos única del proyecto (`bicis`). SSL obligatorio, firewall por IP. Contiene la tabla `trips` (viajes sin manipular), las vistas de limpieza `trip_flags` y `trips_validos`, las agregaciones y el clima. | `modules/database` |

Todos los recursos principales están en el grupo de recursos `rg-bicis-dev`.

### Decisiones de seguridad (nivel mínimo)

- **Sin secretos en el repositorio, la imagen ni el código.** Los secretos de la aplicación están en Key Vault; los del pipeline, en los secretos de GitHub; todo lo demás va con identidades gestionadas.
- **Máquina virtual:** el único puerto abierto es el 22, solo desde `allowed_ips`. La ETL no recibe conexiones.
- **PostgreSQL:** acceso público limitado por firewall a `allowed_ips` y a la IP de la máquina virtual. No se usa «permitir acceso desde servicios de Azure» ni reglas `0.0.0.0`.
- **Registry:** la VM descarga con rol `AcrPull`; el pipeline publica con rol `AcrPush`.
- **Key Vault:** la VM tiene `Key Vault Secrets User`; la identidad que ejecuta Terraform tiene `Key Vault Secrets Officer`.
- **Blob:** la VM accede con su identidad y un rol de datos de Blob, nunca con las claves de la cuenta.

### Estructura del repositorio

```
.
├── src/                    ← código de la ETL (proyecto uv); schema.sql = tablas, claves y vistas de limpieza
├── tests/                  ← pruebas (pytest)
├── notebooks/              ← análisis exploratorio y predicción (leen de PostgreSQL)
├── pyproject.toml, uv.lock ← dependencias y comando `etl`
├── Dockerfile              ← imagen de la ETL
├── terraform/
│   ├── bootstrap/          ← cuenta del estado y alerta de presupuesto (se ejecuta una vez)
│   ├── modules/            ← network, compute, registry, storage, keyvault, database
│   ├── main.tf, variables.tf, outputs.tf
│   └── backend.tf          ← dónde se guarda el estado remoto
└── .github/workflows/
    ├── terraform.yml       ← PR: fmt, validate, plan · main: apply + publica la imagen en el registry
    ├── docker.yml          ← PR: tests (pytest) y construcción de la imagen
    └── destroy.yml         ← manual: destruye la infraestructura
```

## Requisitos previos (WSL en Windows / macOS)

Se necesita **Terraform 1.9 o superior**.

### Windows (con WSL)

1. Instalar WSL con Ubuntu desde PowerShell como administrador:
   ```powershell
   wsl --install -d Ubuntu
   ```
2. Reiniciar, abrir Ubuntu y crear usuario. **Todos los comandos de este README se ejecutan dentro de WSL**, no en PowerShell. Clonar el repositorio dentro del sistema de ficheros de Linux (`~/`), no en `/mnt/c/`.
3. Instalar las herramientas en Ubuntu:
   ```bash
   # Azure CLI
   curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

   # Terraform (repositorio oficial de HashiCorp)
   wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
   echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
   sudo apt update && sudo apt install -y terraform

   # uv
   curl -LsSf https://astral.sh/uv/install.sh | sh

   # Git
   sudo apt install -y git
   ```
4. Docker: instalar Docker Desktop en Windows y activar la integración con WSL (*Settings → Resources → WSL integration*). Solo es necesario si vas a construir la imagen en local.

### macOS

Con [Homebrew](https://brew.sh):

```bash
brew install azure-cli terraform uv git
brew install --cask docker   # solo para construir la imagen en local
```

### Comprobar la instalación (ambos sistemas)

```bash
az --version
terraform -version
uv --version
git --version
```

### Acceso a Azure

```bash
az login
az account show   # comprobar que es la suscripción del grupo
```

Si no eres el dueño de la suscripción, Ana García debe invitarte antes como invitado y asignarte un rol (ver [Quién tiene acceso a qué](#quién-tiene-acceso-a-qué)).

## Bootstrap del estado remoto

Terraform no puede guardar su estado en algo que todavía no existe, así que la cuenta de almacenamiento del estado se crea **una sola vez** desde `terraform/bootstrap/`, antes que todo lo demás. Lo hace **una única persona**: Ana García, dueña de la suscripción. El mismo bootstrap crea la alerta de presupuesto (`budget.tf`).

```bash
cd terraform/bootstrap
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
terraform init
terraform apply
terraform output
```

Los *outputs* dan el grupo de recursos, la cuenta de almacenamiento y el contenedor del estado, y van en `terraform/backend.tf`:

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "sttfstate36et3e"
    container_name       = "tfstate"
    key                  = "infra.tfstate"
    use_azuread_auth     = true
  }
}
```

Notas importantes:

- **El estado contiene secretos** (por ejemplo, la contraseña de PostgreSQL en texto plano). Los ficheros `.tfstate` están en el `.gitignore` y nunca se suben al repositorio. El contenedor del estado es privado.
- El estado del propio bootstrap es local (`terraform/bootstrap/terraform.tfstate`). **No se sube a Git.** Lo guarda Ana García: se necesita para destruir la cuenta del estado al final.
- Esta cuenta es la única excepción a «`terraform destroy` lo elimina todo».
- Para dar al pipeline y al resto del grupo permiso de lectura y escritura sobre el estado, añade sus *object IDs* a la variable `state_access_object_ids` del bootstrap y vuelve a ejecutar `terraform apply` (ver tabla de accesos).

## Despliegue

**Solo el pipeline aplica cambios.** En local se puede ejecutar `terraform plan`, pero nunca `terraform apply`: si dos personas aplican a la vez se pisan los cambios.

### 1. Configuración previa (una vez)

1. **Variables de Terraform.** Las IP del grupo van en una variable, nunca a mano en el portal (el siguiente `apply` borraría cualquier regla manual). Crear un fichero local `terraform/terraform.tfvars` (ignorado por Git) a partir de `example.tfvars`:
   ```hcl
   allowed_ips = ["<ip-ana>", "<ip-alejandra>", "<ip-julia>", "<ip-daniel>"]
   ```
   En el pipeline, esta variable se pasa desde una *variable* de GitHub (`ALLOWED_IPS`, en formato JSON, p. ej. `["1.2.3.4","5.6.7.8"]`), y la clave SSH pública desde otra (`SSH_PUBLIC_KEY`).
2. **Identidad del pipeline.** La identidad `id-github-actions` (identidad administrada asignada por el usuario, *User Assigned*, con credencial federada OIDC; se crea a mano una vez en el grupo `rg-tfstate`) tiene:
   - Rol `Contributor` y `User Access Administrator` en la suscripción (o en el grupo de recursos), porque Terraform crea asignaciones de roles.
   - Rol `Storage Blob Data Contributor` sobre la cuenta del estado.
   - Rol `AcrPush` sobre el registry (lo asigna Terraform).
   - Rol `Key Vault Secrets Officer` sobre el Key Vault (lo asigna Terraform).
3. **Secretos y variables del repositorio** (*Settings → Secrets and variables → Actions*):

   | Nombre | Tipo | Contenido |
   |---|---|---|
   | `AZURE_CLIENT_ID` | Secreto | ID de cliente de `id-github-actions` |
   | `AZURE_TENANT_ID` | Secreto | ID del tenant |
   | `AZURE_SUBSCRIPTION_ID` | Secreto | ID de la suscripción |
   | `ALLOWED_IPS` | Variable | Lista JSON con las IP del grupo, p. ej. `["1.2.3.4","5.6.7.8"]` |
   | `SSH_PUBLIC_KEY` | Variable | Contenido del fichero `.pub` de la clave SSH para entrar en la VM |

   Ya no hace falta ninguna variable con el nombre del registry: el workflow lo resuelve solo y el nombre es estable entre `destroy` y `apply`.

### 2. Flujo normal de trabajo

1. Crear una rama y abrir un **pull request** contra `main`. El pipeline (`terraform.yml` y `docker.yml`) ejecuta:
   - `terraform fmt -check`
   - `terraform validate`
   - `terraform plan`
   - tests de la ETL (`pytest`)
   - construcción de la imagen Docker (sin publicarla)
2. Revisar el plan en el PR y esperar a que todo salga en verde.
3. Al **fusionar en `main`**, `terraform.yml` ejecuta `terraform apply` y, cuando termina, publica la imagen en Azure Container Registry (job `publish`).

### 3. Primer despliegue desde cero

Con el bootstrap hecho y los secretos y variables configurados:

1. Fusionar a `main`. El `apply` crea toda la infraestructura (incluido el registry, vacío) y el job `publish` sube a continuación la imagen `etl:latest`. No hay pasos manuales.
2. Entrar en la VM y lanzar la ETL (ver [Cómo ejecutar la ETL](#cómo-ejecutar-la-etl)).

**No hay dependencia entre la creación de la VM y la imagen.** El `cloud-init` de la VM solo instala Docker y Azure CLI; la imagen se descarga cada vez que se lanza `run-etl.sh`. Basta con que la imagen esté publicada antes de lanzar la ETL.

El nombre del registry lleva un sufijo derivado del ID de la suscripción, así que **no cambia** tras un `destroy` y un nuevo `apply`.

### Aviso: nombres con sufijo aleatorio

El servidor PostgreSQL, el Key Vault y la cuenta de almacenamiento llevan un sufijo aleatorio, y la IP pública de la VM cambia tras un `destroy` y un nuevo `apply`. Por eso este README no fija sus nombres: se consultan siempre con `terraform output` (desde `terraform/`), que muestra `acr_name`, `vm_public_ip`, `ssh_command`, `postgres_fqdn`, `storage_account_name` y `key_vault_name`.

### Aviso: Key Vault y eliminación temporal

Cuando se elimina un Key Vault, Azure lo conserva unos días en estado de eliminación temporal y no permite crear otro con el mismo nombre. Para que `destroy` y `apply` funcionen seguidos se hacen dos cosas:

- El nombre lleva un sufijo aleatorio: `kv-bicis-dev-<6 caracteres>`.
- El provider `azurerm` de `main.tf` tiene `purge_soft_delete_on_destroy = true`, así que el vault se purga al destruirlo.

La retención de borrado temporal es de 7 días y la protección contra purga está desactivada.

### Aviso: coste

- **Alerta de presupuesto** `presupuesto-mensual`, definida en `terraform/bootstrap/budget.tf`: 80 al mes (en la moneda de la suscripción). Avisa al 50 %, 80 % y 100 % del gasto real.
- Detén o destruye lo que no uses. PostgreSQL Flexible se puede detener, pero Azure lo vuelve a arrancar solo pasados 7 días.

## Quién tiene acceso a qué

La suscripción es de **Ana García**. El resto del grupo entra como invitado con un rol en la suscripción.

### Personas

| Persona | Rol en la suscripción | Responsabilidad en el proyecto |
|---|---|---|
| Ana García | `Owner` | Ejecuta el bootstrap, gestiona roles y facturación |
| Alejandra Sahagún | `Contributor` | Red y compute (VM, cloud-init) |
| Julia Rodríguez | `Contributor` | Registry, Dockerfile, imagen y pipeline |
| Daniel Abascal | `Contributor` | Storage, Key Vault y base de datos |

Además: todos los miembros y el profesor tienen acceso al repositorio de GitHub.

`Contributor` no permite leer el estado remoto, porque falta un rol de datos sobre la cuenta del estado. Para ejecutar `terraform plan` en local, el *object ID* de cada miembro debe estar en `state_access_object_ids` del bootstrap.

### Identidades y recursos

| Quién o qué | Recurso | Rol / permiso |
|---|---|---|
| `id-github-actions` (pipeline) | Suscripción / grupo de recursos | `Contributor` + `User Access Administrator` |
| `id-github-actions` | Cuenta del estado de Terraform | `Storage Blob Data Contributor` |
| `id-github-actions` | Container Registry | `AcrPush` |
| `id-github-actions` (ejecuta Terraform) | Key Vault | `Key Vault Secrets Officer` |
| `bicis-dev-vm-identity` (identidad gestionada de la VM) | Container Registry | `AcrPull` |
| `bicis-dev-vm-identity` | Key Vault | `Key Vault Secrets User` |
| `bicis-dev-vm-identity` | Blob Storage | `Storage Blob Data Contributor` |
| Miembros del grupo | PostgreSQL | Firewall: IP en `allowed_ips`; usuario `pgadmin` y contraseña (leída de Key Vault) |
| Miembros del grupo | VM | SSH (puerto 22) solo desde `allowed_ips` |

### Dónde está cada secreto

| Secreto | Dónde vive |
|---|---|
| Contraseña de PostgreSQL | Key Vault, secreto `postgres-password` (la VM la lee al arrancar y se la pasa al contenedor) |
| Credenciales del pipeline | Secretos de GitHub (`AZURE_*`) o federación OIDC |
| Acceso al registry y a Blob desde la VM | Identidad gestionada (sin secretos) |
| Estado de Terraform | Contenedor privado en la cuenta del estado (contiene secretos) |

## Cómo ejecutar la ETL

### Variables de entorno

`run-etl.sh` las pasa al contenedor en la VM.

| Variable | Valor |
|---|---|
| `POSTGRES_HOST` | FQDN del servidor (`terraform output postgres_fqdn`) |
| `POSTGRES_DB` | `bicis` |
| `POSTGRES_USER` | `pgadmin` |
| `POSTGRES_PASSWORD` | La lee del Key Vault al arrancar |
| `POSTGRES_SSLMODE` | `require` |
| `STORAGE_ACCOUNT_NAME` | Cuenta de la ETL (`terraform output storage_account_name`) |
| `AZURE_CLIENT_ID` | ID de cliente de la identidad de la VM (`bicis-dev-vm-identity`) |

Opcionales, con valor por defecto:

| Variable | Por defecto |
|---|---|
| `POSTGRES_PORT` | `5432` |
| `BLOB_CONTAINER_RAW` | `raw` |
| `BLOB_CONTAINER_STAGING` | `staging` |
| `ETL_INICIO` | `2025-01-01` |
| `ETL_FIN_EXCL` | `2026-07-01` (el mes final no se incluye) |
| `ETL_DATA_DIR` | `data` (solo en local) |

Nunca se guardan en el repositorio.

### En local (desarrollo)

La ETL es un proyecto de uv y se lanza con un solo comando:

```bash
uv sync
uv run etl --mes 202501          # uno o varios meses: --mes 202501 202502
uv run etl --todos               # los 18 meses y el clima
uv run pytest                    # pruebas
```

Sin `POSTGRES_HOST` ni `STORAGE_ACCOUNT_NAME` la ETL escribe los ficheros en `./data` y omite la carga en PostgreSQL. Para cargar en una base de datos hay que exportar antes las variables de la tabla.

### En local con Docker (probar la imagen)

```bash
docker build -t etl:local .
docker run --rm --env-file .env etl:local --mes 202501
```

La imagen no contiene secretos; el contenedor recibe la configuración al arrancar. El `ENTRYPOINT` de la imagen es `etl`, así que los argumentos (`--mes ...`, `--todos`) se pasan directamente al final del comando.

### En la máquina virtual de Azure

1. Conectarse por SSH (solo funciona desde una IP de `allowed_ips`). Desde `terraform/`:
   ```bash
   terraform output ssh_command
   ```
   Da el comando completo; el usuario es `azureuser` y la IP es `vm_public_ip`.
2. Lanzar la ETL con `run-etl.sh` (instalado por `cloud-init` en `/usr/local/bin`; necesita `sudo`). El script descarga la imagen `etl:latest` del registry con la identidad de la VM, lee la contraseña de Key Vault y arranca el contenedor con las variables de entorno, pasándole los argumentos recibidos:
   ```bash
   sudo run-etl.sh --mes 202501            # un mes
   sudo run-etl.sh --mes 202501 202502     # varios meses
   sudo run-etl.sh --todos                 # los 18 meses y el clima
   ```
   Los ficheros se procesan mes a mes: cargar todos los meses de golpe en memoria hace fallar la máquina virtual. Cada mes se carga en su propia transacción y repetirlo no duplica datos.

### Comprobar que ha funcionado

- En Blob Storage aparecen los ficheros del mes en los contenedores `raw` y `staging`.
- Conectarse a PostgreSQL (solo desde una IP de `allowed_ips`, con SSL). El FQDN sale de `terraform output postgres_fqdn` y la contraseña, del secreto `postgres-password` del Key Vault (`terraform output key_vault_name`):
  ```bash
  psql "host=<postgres_fqdn> dbname=bicis user=pgadmin sslmode=require"
  ```
  ```sql
  SELECT count(*) FROM trips;           -- viajes sin manipular (todos los de la ventana, sin duplicados)
  SELECT count(*) FROM trips_validos;   -- viajes tras la limpieza (7.851.694 con los 18 meses)
  SELECT * FROM etl_log ORDER BY mes;   -- un registro por mes cargado
  ```

### Esquema de la base de datos

| Objeto | Qué es |
|---|---|
| `trips` | Viajes tal cual vienen de Divvy, sin duplicados (clave primaria `ride_id`) |
| `trip_flags` (vista) | Una bandera booleana por cada regla de limpieza de nulos y valores anómalos |
| `trips_validos` (vista) | Viajes que no incumplen ninguna regla que excluye. Es la base del análisis |
| `daily_usage`, `hourly_usage`, `station_flow` | Agregaciones de los viajes válidos |
| `weather_window`, `weather_history` | Clima diario (Open-Meteo) |
| `etl_log` | Un registro por mes cargado, con los recuentos de cada bandera |

La limpieza se hace **sobre la base de datos**: cambiar una regla es modificar la vista `trip_flags` en `src/chicago_etl/schema.sql`, sin recargar los viajes. Si se cambia la definición de las tablas agregadas, hay que borrarlas (`DROP TABLE ...`) y recargar los meses.

## Cómo destruir todo

> **Antes de destruir:** si hay datos que importan, exportarlos. Los ficheros originales están en Blob, así que la base de datos se puede reconstruir, pero la recarga lleva tiempo.

### 1. Infraestructura principal

La destrucción la hace **el pipeline, no un portátil**, con el workflow manual `destroy.yml`:

1. Ir a *Actions → Destroy → Run workflow*.
2. Escribir `DESTRUIR` cuando lo pida.
3. El workflow se autentica con `id-github-actions` y ejecuta `terraform destroy`.

Lo puede lanzar cualquier miembro con permiso de escritura en el repositorio. Elimina red, VM, registry, almacenamiento, Key Vault y PostgreSQL.

Si después se quiere volver a desplegar de inmediato, ver el aviso sobre el Key Vault en [Despliegue](#despliegue). Tras un nuevo `apply`, el job `publish` vuelve a subir la imagen al registry de forma automática.

### 2. Cuenta del estado (solo al terminar el proyecto)

El workflow **no** elimina la cuenta del estado ni la alerta de presupuesto, que están en el bootstrap. Cuando ya no se necesite nada más, Ana García ejecuta en local:

```bash
cd terraform/bootstrap
terraform destroy
```

Requiere el estado local del bootstrap (ver [Bootstrap](#bootstrap-del-estado-remoto)). Si se ha perdido, eliminar a mano el grupo de recursos `rg-tfstate` desde el portal o con `az group delete --name rg-tfstate`.

### 3. Comprobación final

```bash
az resource list --resource-group rg-bicis-dev -o table
az keyvault list-deleted -o table   # no debería quedar ninguno: el provider los purga
```

Revisar también en el portal de costes que no queda ningún recurso facturando.