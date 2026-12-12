resource "random_string" "sufijo" {
  length  = 6
  upper   = false
  special = false
}

resource "azurerm_postgresql_flexible_server" "this" {
  name                = "psql-${var.name_prefix}-${random_string.sufijo.result}"
  resource_group_name = var.resource_group_name
  location            = var.location
  version             = var.postgres_version
  sku_name            = var.sku_name
  storage_mb          = var.storage_mb
  tags                = var.tags

  administrator_login    = var.administrator_login
  administrator_password = var.administrator_password

  # Acceso público limitado por firewall (regla por IP, más abajo y en la raíz).
  public_network_access_enabled = true

  # Copias de seguridad automáticas: base de la restauración a un punto en el tiempo.
  backup_retention_days        = 7
  geo_redundant_backup_enabled = false
  lifecycle {
    # Azure asigna la zona de disponibilidad al crear el servidor; Terraform no debe cambiarla
    ignore_changes = [zone]
  }

}

# SSL obligatorio.
resource "azurerm_postgresql_flexible_server_configuration" "ssl" {
  name      = "require_secure_transport"
  server_id = azurerm_postgresql_flexible_server.this.id
  value     = "on"
}

resource "azurerm_postgresql_flexible_server_database" "this" {
  name      = var.database_name
  server_id = azurerm_postgresql_flexible_server.this.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

# Una regla por IP del grupo. Nunca la regla 0.0.0.0 ("servicios de Azure").
resource "azurerm_postgresql_flexible_server_firewall_rule" "grupo" {
  for_each = { for i, ip in var.allowed_ips : "grupo-${i}" => ip }

  name             = each.key
  server_id        = azurerm_postgresql_flexible_server.this.id
  start_ip_address = each.value
  end_ip_address   = each.value
}
