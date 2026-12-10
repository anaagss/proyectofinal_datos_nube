
# Cuenta de almacenamiento de Azure
resource "azurerm_storage_account" "main" {
  name                     = var.storage_account_name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false

  tags = var.tags
}

# Contenedor para los ficheros originales
resource "azurerm_storage_container" "raw" {
  name                  = "raw"
  storage_account_id    = azurerm_storage_account.main.id
  container_access_type = "private"
}

# Contenedor para los datos intermedios
resource "azurerm_storage_container" "intermediate" {
  name                  = "intermediate"
  storage_account_id    = azurerm_storage_account.main.id
  container_access_type = "private"
}

# Permisos de acceso para la maquina virtual
resource "azurerm_role_assignment" "vm_storage" {
  scope                = azurerm_storage_account.main.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = var.vm_principal_id
}
