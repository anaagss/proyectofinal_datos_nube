
# Identificador del servidor PostgreSQL
output "postgresql_server_id" {
  description = "ID del servidor PostgreSQL"
  value       = azurerm_postgresql_flexible_server.main.id
}

# Nombre del servidor
output "postgresql_server_name" {
  description = "Nombre del servidor PostgreSQL"
  value       = azurerm_postgresql_flexible_server.main.name
}

# Direccion del servidor
output "postgresql_fqdn" {
  description = "Direccion FQDN del servidor PostgreSQL"
  value       = azurerm_postgresql_flexible_server.main.fqdn
}

# Nombre de la base de datos
output "database_name" {
  description = "Nombre de la base de datos"
  value       = azurerm_postgresql_flexible_server_database.main.name
}

# Usuario administrador
output "administrator_login" {
  description = "Usuario administrador de PostgreSQL"
  value       = azurerm_postgresql_flexible_server.main.administrator_login
}
