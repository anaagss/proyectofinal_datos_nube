
variable "server_name" {
  description = "Nombre unico del servidor PostgreSQL"
  type        = string
}

variable "resource_group_name" {
  description = "Grupo de recursos de Azure"
  type        = string
}

variable "location" {
  description = "Region de Azure"
  type        = string
}

variable "postgres_version" {
  description = "Version de PostgreSQL"
  type        = string
  default     = "16"
}

variable "administrator_login" {
  description = "Usuario administrador de PostgreSQL"
  type        = string
  default     = "pgadmin"
}

variable "administrator_password" {
  description = "Contraseña del administrador de PostgreSQL"
  type        = string
  sensitive   = true
}

variable "database_name" {
  description = "Nombre de la base de datos del proyecto"
  type        = string
  default     = "etl"
}

variable "storage_mb" {
  description = "Almacenamiento del servidor en MB"
  type        = number
  default     = 32768
}

variable "sku_name" {
  description = "SKU del servidor PostgreSQL"
  type        = string
  default     = "B_Standard_B1ms"
}

variable "backup_retention_days" {
  description = "Dias de retencion de copias de seguridad"
  type        = number
  default     = 7
}

variable "allowed_ips" {
  description = "IPs publicas autorizadas para acceder a PostgreSQL"
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Etiquetas de los recursos"
  type        = map(string)
  default     = {}
}

variable "key_vault_id" {
  description = "Identificador de Azure Key Vault"
  type        = string
}

variable "db_password_secret_name" {
  description = "Nombre del secreto de PostgreSQL"
  type        = string
  default     = "postgres-password"
}
