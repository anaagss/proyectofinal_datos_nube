# Identificador de Azure Key Vault
output "key_vault_id" {
  description = "ID de Azure Key Vault"
  value       = azurerm_key_vault.main.id
}

# Nombre de Azure Key Vault
output "key_vault_name" {
  description = "Nombre de Azure Key Vault"
  value       = azurerm_key_vault.main.name
}

# URL de Azure Key Vault
output "key_vault_uri" {
  description = "URL de acceso a Azure Key Vault"
  value       = azurerm_key_vault.main.vault_uri
}