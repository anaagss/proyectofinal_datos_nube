# ==========================================
# CONFIGURACION GENERAL
# ==========================================

variable "name_prefix" {
  description = "Prefijo de los recursos"
  type        = string
  default     = "etl"
}

variable "project" {
  description = "Nombre corto del proyecto"
  type        = string
  default     = "etl"
}

variable "environment" {
  description = "Entorno del proyecto"
  type        = string
  default     = "dev"
}

variable "resource_group_name" {
  description = "Grupo de recursos existente en Azure"
  type        = string
}

variable "location" {
  description = "Region de Azure"
  type        = string
  default     = "denmarkeast"
}

variable "tags" {
  description = "Etiquetas de los recursos"
  type        = map(string)
  default     = {}
}

# ==========================================
# NETWORK
# ==========================================

variable "ssh_allowed_ips" {
  description = "Rangos IP autorizados para SSH"
  type        = list(string)
}

variable "database_allowed_ips" {
  description = "Direcciones IPv4 autorizadas para PostgreSQL"
  type        = list(string)
  default     = []
}

# ==========================================
# KEY VAULT
# ==========================================

variable "key_vault_name" {
  description = "Nombre unico del Key Vault"
  type        = string
}

# ==========================================
# STORAGE
# ==========================================

variable "storage_account_name" {
  description = "Nombre unico de la cuenta Storage"
  type        = string
}

# ==========================================
# REGISTRY
# ==========================================

variable "acr_push_principal_ids" {
  description = "Identidades autorizadas para subir imagenes al ACR"
  type        = list(string)
  default     = []
}

# ==========================================
# DATABASE
# ==========================================

variable "postgresql_server_name" {
  description = "Nombre del servidor PostgreSQL"
  type        = string
}

variable "postgres_version" {
  type    = string
  default = "16"
}

variable "postgresql_admin" {
  type    = string
  default = "pgadmin"
}

variable "postgresql_password" {
  description = "Contraseña del administrador PostgreSQL"
  type        = string
  sensitive   = true
}

variable "database_name" {
  type    = string
  default = "etl"
}

variable "postgresql_storage_mb" {
  type    = number
  default = 32768
}

variable "postgresql_sku" {
  type    = string
  default = "B_Standard_B1ms"
}

variable "backup_retention_days" {
  type    = number
  default = 7
}

variable "db_password_secret_name" {
  type    = string
  default = "postgres-password"
}

# ==========================================
# COMPUTE
# ==========================================

variable "vm_size" {
  type    = string
  default = "Standard_B2s"
}

variable "vm_admin_username" {
  type    = string
  default = "azureuser"
}

variable "ssh_public_key" {
  description = "Contenido de la clave publica SSH"
  type        = string
}

variable "image_name" {
  description = "Imagen Docker utilizada por la ETL"
  type        = string
  default     = "etl:latest"
}
