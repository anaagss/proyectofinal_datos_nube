output "resource_group_name" {
  value = azurerm_resource_group.main.name
}

output "acr_name" {
  description = "Nombre del registro: va en la variable ACR_NAME de GitHub"
  value       = module.registry.name
}

output "acr_login_server" {
  value = module.registry.login_server
}

output "vm_public_ip" {
  value = module.compute.public_ip
}

output "ssh_command" {
  value = module.compute.ssh_command
}

output "postgres_fqdn" {
  value = module.database.fqdn
}

output "postgres_database" {
  value = module.database.database_name
}

output "storage_account_name" {
  value = module.storage.name
}

output "key_vault_name" {
  value = module.keyvault.name
}
