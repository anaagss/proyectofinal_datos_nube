# Evidencias de trabajo - Compañero 3

## 1. Responsabilidad

Implementación e integración de los módulos Terraform:
- Storage
- Key Vault
- Database (PostgreSQL)

## 2. Acceso al backend remoto de Azure

Se ha obtenido el rol Storage Blob Data Contributor
sobre la cuenta de almacenamiento sttfstate36et3e.

Cuenta utilizada:
dabasmor@myuax.com

Se ha comprobado el acceso mediante Azure CLI:

- Cuenta de almacenamiento: sttfstate36et3e
- Contenedor: tfstate
- Archivo de estado: infra.tfstate

Resultado: acceso correcto al contenedor y lectura del
archivo de estado remoto.

## 3. Inicialización de Terraform

Se ha ejecutado:

terraform -chdir=terraform init -reconfigure

Resultado:

Successfully configured the backend "azurerm"!
Terraform has been successfully initialized!

El proyecto ha quedado conectado al backend remoto
de Azure.

## 4. Comprobación del estado remoto

Inicialmente apareció un error al adquirir el bloqueo
del estado.

Se inspeccionó el blob infra.tfstate mediante Azure CLI.
La comprobación mostró:

- leaseState: available
- leaseStatus: unlocked

Posteriormente se consiguió ejecutar Terraform Plan
y adquirir correctamente el bloqueo del estado.

## 5. Planificación de infraestructura

Se ejecutó:

terraform -chdir=terraform plan -refresh=false

Resultado obtenido:

Plan: 22 to add, 0 to change, 0 to destroy.

Esto demuestra que Terraform pudo generar un plan
utilizando el backend remoto.

IMPORTANTE:
El plan corresponde a la infraestructura completa
del proyecto, no exclusivamente a los módulos
del compañero 3.

La generación del plan no implica que los recursos
se hayan desplegado en Azure.

## 6. Módulos del compañero 3

### Storage
- Cuenta de almacenamiento Azure StorageV2.
- Nivel Standard y replicación LRS.
- HTTPS obligatorio y TLS 1.2.
- Contenedor privado raw.
- Contenedor privado intermediate.

### Key Vault
- Azure Key Vault con SKU Standard.
- Autorización mediante RBAC.
- Protección contra eliminación definitiva.
- Retención de eliminación de 7 días.

### Database
- Azure Database for PostgreSQL Flexible Server.
- Base de datos del proyecto.
- Configuración SSL obligatoria.
- Reglas de firewall configurables.
- Contraseña almacenada en Azure Key Vault.

## 7. Validaciones realizadas

- terraform fmt -check -recursive
- terraform validate
- terraform init -backend=false
- terraform plan -refresh=false

Las validaciones locales de formato y configuración
se completaron correctamente.

La inicialización del backend remoto y la generación
del plan también se completaron correctamente.

## 8. Tareas pendientes

Queda pendiente el despliegue y la comprobación
funcional de los servicios reales:

- Subida y descarga de archivos en Storage.
- Escritura y lectura del secreto en Key Vault.
- Conexión SSL con PostgreSQL.

Estas pruebas requieren el acceso correspondiente
a los recursos y permisos RBAC necesarios.

## 9. Conclusión

Se han implementado los módulos Storage, Key Vault
y Database, se han integrado en Terraform y se han
validado localmente.

También se ha conseguido acceder al backend remoto
de Azure y generar un plan de infraestructura.

El despliegue y las pruebas funcionales quedan
pendientes de los permisos necesarios en Azure.
