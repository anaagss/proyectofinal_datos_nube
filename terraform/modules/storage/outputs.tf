
# Identificador de la cuenta de almacenamiento
output "storage_account_id" {
  description = "ID de la cuenta de almacenamiento"
  value       = azurerm_storage_account.main.id
}

# Nombre de la cuenta de almacenamiento
output "storage_account_name" {
  description = "Nombre de la cuenta de almacenamiento"
  value       = azurerm_storage_account.main.name
}

# URL del servicio Blob
output "primary_blob_endpoint" {
  description = "URL del servicio Blob Storage"
  value       = azurerm_storage_account.main.primary_blob_endpoint
}

# Nombre del contenedor de archivos originales
output "raw_container_name" {
  description = "Nombre del contenedor de archivos originales"
  value       = azurerm_storage_container.raw.name
}

# Nombre del contenedor de datos intermedios
output "intermediate_container_name" {
  description = "Nombre del contenedor de datos intermedios"
  value       = azurerm_storage_container.intermediate.name
}
