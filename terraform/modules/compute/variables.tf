variable "name_prefix" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "subnet_id" {
  description = "Subred de la VM (output vm_subnet_id del módulo network)."
  type        = string
}

variable "vm_size" {
  description = "Tamaño de la VM. Justificadlo en la memoria."
  type        = string
  default     = "Standard_B2s"
}

variable "admin_username" {
  type    = string
  default = "azureuser"
}

variable "ssh_public_key" {
  description = "Clave pública SSH (contenido, no ruta)."
  type        = string
}

variable "acr_id" {
  type = string
}

variable "acr_name" {
  type = string
}

variable "acr_login_server" {
  type = string
}

variable "image_name" {
  description = "Repositorio:tag de la imagen en el ACR."
  type        = string
  default     = "etl:latest"
}

variable "key_vault_id" {
  type = string
}

variable "key_vault_name" {
  type = string
}

variable "db_password_secret_name" {
  type    = string
  default = "postgres-password"
}

variable "storage_account_id" {
  type = string
}

variable "storage_account_name" {
  type = string
}

variable "pg_host" {
  type = string
}

variable "pg_database" {
  type = string
}

variable "pg_user" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
