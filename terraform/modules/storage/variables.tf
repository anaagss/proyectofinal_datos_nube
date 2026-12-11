variable "project" {
  description = "Nombre corto del proyecto (solo minúsculas y números)"
  type        = string
}

variable "environment" {
  description = "Entorno, por ejemplo dev (solo minúsculas y números)"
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

variable "containers" {
  description = "Contenedores Blob a crear (originales e intermedios de la ETL)"
  type        = list(string)
  default     = ["raw", "staging"]
}

variable "tags" {
  type    = map(string)
  default = {}
}
