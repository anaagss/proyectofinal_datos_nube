
# Servidor Azure Database for PostgreSQL Flexible Server
resource "azurerm_postgresql_flexible_server" "main" {
  name                = var.server_name
  resource_group_name = var.resource_group_name
  location            = var.location

  version                = var.postgres_version
  administrator_login    = var.administrator_login
  administrator_password = var.administrator_password

  storage_mb = var.storage_mb
  sku_name   = var.sku_name

  backup_retention_days        = var.backup_retention_days
  geo_redundant_backup_enabled = false

  public_network_access_enabled = true

  authentication {
    active_directory_auth_enabled = false
    password_auth_enabled         = true
  }

  tags = var.tags
}

# Base de datos del proyecto
resource "azurerm_postgresql_flexible_server_database" "main" {
  name      = var.database_name
  server_id = azurerm_postgresql_flexible_server.main.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

# Obligar a utilizar conexiones SSL
resource "azurerm_postgresql_flexible_server_configuration" "ssl" {
  name      = "require_secure_transport"
  server_id = azurerm_postgresql_flexible_server.main.id
  value     = "on"
}

# Reglas de firewall para las IP autorizadas del grupo
resource "azurerm_postgresql_flexible_server_firewall_rule" "group" {
  for_each = toset(var.allowed_ips)

  name             = "group-${replace(each.value, ".", "-")}"
  server_id        = azurerm_postgresql_flexible_server.main.id
  start_ip_address = each.value
  end_ip_address   = each.value
}


# Guardar la contraseña de PostgreSQL en Azure Key Vault
resource "azurerm_key_vault_secret" "postgres_password" {
  name         = var.db_password_secret_name
  value        = var.administrator_password
  key_vault_id = var.key_vault_id

  content_type = "Contraseña de PostgreSQL"
}
