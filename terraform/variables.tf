variable "location" {
  description = "Región de Azure (la política de Azure for Students restringe las permitidas)"
  type        = string
  default     = "denmarkeast"
}

variable "project" {
  description = "Nombre corto del proyecto (solo minúsculas y números, lo usa el nombre del registro)"
  type        = string
  default     = "bicis"
}

variable "environment" {
  description = "Entorno"
  type        = string
  default     = "dev"
}

variable "allowed_ips" {
  description = "IPs del grupo con acceso por SSH a la VM y a PostgreSQL (IP suelta, sin máscara)"
  type        = list(string)

  validation {
    condition     = length(var.allowed_ips) > 0 && !contains(var.allowed_ips, "0.0.0.0/0") && !contains(var.allowed_ips, "0.0.0.0")
    error_message = "allowed_ips no puede estar vacía ni abrir 0.0.0.0."
  }
}

variable "ssh_public_key" {
  description = "Clave pública SSH para entrar en la VM (contenido del fichero .pub, no la ruta)"
  type        = string
}

variable "vm_size" {
  description = "Tamaño de la VM. Comprobar con az vm list-skus que está permitido en la región"
  type        = string
  default     = "Standard_B2s"
}

variable "db_sku_name" {
  description = "Tamaño de PostgreSQL Flexible"
  type        = string
  default     = "B_Standard_B1ms"
}

variable "db_location" {
  description = "Región de PostgreSQL si la de la suscripción no deja crearlo (null = la misma que el resto)"
  type        = string
  default     = null
}
