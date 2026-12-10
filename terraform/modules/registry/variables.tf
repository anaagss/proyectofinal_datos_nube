variable "project" {
  description = "Nombre corto del proyecto (solo minúsculas y números)"
  type        = string
}

variable "environment" {
  description = "Entorno, por ejemplo dev"
  type        = string
}

variable "location" {
  description = "Región de Azure"
  type        = string
}

variable "resource_group_name" {
  description = "Grupo de recursos donde se crea el registro"
  type        = string
}

variable "acr_push_principal_ids" {
  description = "Identidades con rol AcrPush (por ejemplo la del pipeline)"
  type        = list(string)
  default     = []
}