
variable "resource_group_name" {
  description = "Nombre del grupo de recursos de Azure"
  type        = string
}

variable "location" {
  description = "Region de Azure donde se crearan los recursos"
  type        = string
}

variable "storage_account_name" {
  description = "Nombre unico de la cuenta de almacenamiento"
  type        = string
}

variable "vm_principal_id" {
  description = "Identificador de la identidad gestionada de la maquina virtual"
  type        = string
}

variable "tags" {
  description = "Etiquetas de los recursos"
  type        = map(string)
  default     = {}
}
