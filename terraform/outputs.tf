# ==========================================
# NETWORK
# ==========================================

output "vnet_id" {
  value = module.network.vnet_id
}

output "subnet_id" {
  value = module.network.subnet_id
}

output "nsg_id" {
  value = module.network.nsg_id
}

# ==========================================
# KEY VAULT
# ==========================================

output "key_vault_id" {
  value = module.keyvault.key_vault_id
}

output "key_vault_name" {
  value = module.keyvault.key_vault_name
}

output "key_vault_uri" {
  value = module.keyvault.key_vault_uri
}

# ==========================================
# STORAGE
# ==========================================

output "storage_account_name" {
  value = module.storage.storage_account_name
}

output "storage_account_id" {
  value = module.storage.storage_account_id
}

output "storage_blob_endpoint" {
  value = module.storage.primary_blob_endpoint
}

output "raw_container_name" {
  value = module.storage.raw_container_name
}

output "intermediate_container_name" {
  value = module.storage.intermediate_container_name
}

# ==========================================
# REGISTRY
# ==========================================

output "acr_id" {
  value = module.registry.id
}

output "acr_name" {
  value = module.registry.name
}

output "acr_login_server" {
  value = module.registry.login_server
}

# ==========================================
# DATABASE
# ==========================================

output "postgresql_server_name" {
  value = module.database.postgresql_server_name
}

output "postgresql_fqdn" {
  value = module.database.postgresql_fqdn
}

output "database_name" {
  value = module.database.database_name
}

# ==========================================
# COMPUTE
# ==========================================

output "vm_name" {
  value = module.compute.vm_name
}

output "vm_public_ip" {
  value = module.compute.public_ip
}

output "vm_ssh_command" {
  value = module.compute.ssh_command
}

output "vm_identity_principal_id" {
  value = module.compute.identity_principal_id
}
