output "id" {
  value = azurerm_key_vault.this.id
}

output "name" {
  value = azurerm_key_vault.this.name
}

output "secret_name" {
  value = azurerm_key_vault_secret.db_password.name
}

# La usa el módulo database para crear el servidor. Está marcada como sensible.
output "db_password" {
  value     = random_password.db.result
  sensitive = true
}
