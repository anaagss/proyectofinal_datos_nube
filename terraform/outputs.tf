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
