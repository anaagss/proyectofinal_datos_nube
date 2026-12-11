# Proyecto cloud: ETL de bicicleta compartida de Chicago

## Arquitectura
Recursos principales (todos en la región `denmarkeast`):

- Red virtual con una subred y un NSG (módulo `network`).
- Máquina virtual Linux que ejecuta la ETL en un contenedor (módulo `compute`).
- Azure Container Registry con la imagen de la ETL (módulo `registry`).
- Cuenta de almacenamiento con contenedores Blob para originales e intermedios (módulo `storage`).
- Key Vault con la contraseña de PostgreSQL (módulo `keyvault`).
- PostgreSQL Flexible Server, base de datos del proyecto (módulo `database`).
- Estado remoto de Terraform en una cuenta de almacenamiento aparte (`terraform/bootstrap/`).

## Requisitos previos (WSL en Windows / macOS)
## Bootstrap del estado remoto
## Despliegue
## Quién tiene acceso a qué
## Cómo ejecutar la ETL
## Cómo destruir todo
