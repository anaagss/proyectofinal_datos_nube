output "public_ip" {
  value = azurerm_public_ip.vm.ip_address
}

output "vm_name" {
  value = azurerm_linux_virtual_machine.this.name
}

output "identity_principal_id" {
  value = azurerm_user_assigned_identity.vm.principal_id
}

output "identity_client_id" {
  value = azurerm_user_assigned_identity.vm.client_id
}

output "ssh_command" {
  value = "ssh ${var.admin_username}@${azurerm_public_ip.vm.ip_address}"
}
