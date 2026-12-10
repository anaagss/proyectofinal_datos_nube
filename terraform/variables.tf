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
