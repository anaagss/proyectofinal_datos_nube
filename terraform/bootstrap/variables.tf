
variable "location" {
  description = "Región de Azure"
  type        = string
  default     = "denmarkeast"
}

variable "state_access_object_ids" {
  description = "Object IDs de usuarios o identidades con acceso al estado (compañeros, pipeline)"
  type        = list(string)
  default     = []
}
