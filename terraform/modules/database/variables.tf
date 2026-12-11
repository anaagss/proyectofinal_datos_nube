variable "name_prefix" {
  description = "Prefijo del nombre, por ejemplo bicis-dev (el nombre final lleva sufijo aleatorio)"
  type        = string
}

variable "location" {
  description = "Región de Azure"
  type        = string
}

variable "resource_group_name" {
  description = "Grupo de recursos"
  type        = string
}

variable "administrator_password" {
  description = "Contraseña del administrador (viene del módulo keyvault)"
  type        = string
  sensitive   = true
}

variable "administrator_login" {
  description = "Usuario administrador (no puede ser admin, root, postgres...)"
  type        = string
  default     = "pgadmin"
}

variable "database_name" {
  description = "Base de datos del proyecto"
  type        = string
  default     = "bicis"
}

variable "allowed_ips" {
  description = "IPs del grupo con acceso a la base de datos (IP suelta, sin máscara)"
  type        = list(string)
}

variable "sku_name" {
  description = "Tamaño del servidor. Justificadlo en la memoria."
  type        = string
  default     = "B_Standard_B1ms"
}

variable "storage_mb" {
  description = "Almacenamiento en MB (valores válidos: 32768, 65536, 131072...)"
  type        = number
  default     = 32768
}

variable "postgres_version" {
  type    = string
  default = "16"
}

variable "tags" {
  type    = map(string)
  default = {}
}
