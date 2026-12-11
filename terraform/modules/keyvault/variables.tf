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

variable "secret_name" {
  description = "Nombre del secreto con la contraseña de PostgreSQL (lo lee la VM)"
  type        = string
  default     = "postgres-password"
}

variable "tags" {
  type    = map(string)
  default = {}
}
