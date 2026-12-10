variable "resource_group_name" {
  description = "Nombre del grupo de recursos de Azure"
  type        = string
}

variable "location" {
  description = "Region de Azure donde se crearan los recursos"
  type        = string
}

variable "key_vault_name" {
  description = "Nombre unico de Azure Key Vault"
  type        = string
}

variable "tenant_id" {
  description = "Identificador del tenant de Azure"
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