
variable "vnet_name" {
  type        = string
  description = "Nombre de la red virtual"
}

variable "subnet_name" {
  type        = string
  description = "Nombre de la subred"
}

variable "nsg_name" {
  type        = string
  description = "Nombre del grupo de seguridad"
}

variable "location" {
  type        = string
  description = "Región de Azure"
}

variable "resource_group_name" {
  type        = string
  description = "Grupo de recursos"
}

variable "allowed_ips" {
  type        = list(string)
  description = "IPs autorizadas para conectarse por SSH"
}
