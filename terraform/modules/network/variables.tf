variable "name_prefix" {
  description = "Prefijo para nombrar los recursos (p. ej. bicis-dev)."
  type        = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "vnet_address_space" {
  type    = list(string)
  default = ["10.0.0.0/16"]
}

variable "vm_subnet_prefix" {
  type    = string
  default = "10.0.1.0/24"
}

variable "allowed_ips" {
  description = "IPs del grupo con acceso SSH, en formato CIDR (p. ej. 83.45.1.10/32)."
  type        = list(string)

  validation {
    condition     = length(var.allowed_ips) > 0 && !contains(var.allowed_ips, "0.0.0.0/0") && !contains(var.allowed_ips, "*")
    error_message = "allowed_ips no puede estar vacía ni abrir 0.0.0.0/0."
  }
}

variable "tags" {
  type    = map(string)
  default = {}
}
