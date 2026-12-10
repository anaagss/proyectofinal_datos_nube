terraform {
  required_version = ">= 1.9"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }

    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {}
}

data "azurerm_client_config" "current" {}

# ==========================================
# 1. NETWORK
# ==========================================

module "network" {
  source = "./modules/network"

  vnet_name           = "${var.name_prefix}-vnet"
  subnet_name         = "${var.name_prefix}-subnet"
  nsg_name            = "${var.name_prefix}-nsg"
  location            = var.location
  resource_group_name = var.resource_group_name
  allowed_ips         = var.ssh_allowed_ips
}

# ==========================================
# 2. KEY VAULT
# ==========================================

module "keyvault" {
  source = "./modules/keyvault"

  key_vault_name      = var.key_vault_name
  resource_group_name = var.resource_group_name
  location            = var.location
  tenant_id           = data.azurerm_client_config.current.tenant_id
  tags                = var.tags
}

# ==========================================
# 3. STORAGE
# ==========================================

module "storage" {
  source = "./modules/storage"

  storage_account_name = var.storage_account_name
  resource_group_name  = var.resource_group_name
  location             = var.location
  tags                 = var.tags
}

# ==========================================
# 4. CONTAINER REGISTRY
# ==========================================

module "registry" {
  source = "./modules/registry"

  project                = var.project
  environment            = var.environment
  location               = var.location
  resource_group_name    = var.resource_group_name
  acr_push_principal_ids = var.acr_push_principal_ids
}

# ==========================================
# 5. DATABASE
# ==========================================

module "database" {
  source = "./modules/database"

  server_name         = var.postgresql_server_name
  resource_group_name = var.resource_group_name
  location            = var.location

  postgres_version       = var.postgres_version
  administrator_login    = var.postgresql_admin
  administrator_password = var.postgresql_password

  database_name         = var.database_name
  storage_mb            = var.postgresql_storage_mb
  sku_name              = var.postgresql_sku
  backup_retention_days = var.backup_retention_days

  allowed_ips = var.database_allowed_ips

  key_vault_id            = module.keyvault.key_vault_id
  db_password_secret_name = var.db_password_secret_name

  tags = var.tags
}

# ==========================================
# 6. COMPUTE (VIRTUAL MACHINE)
# ==========================================

module "compute" {
  source = "./modules/compute"

  name_prefix         = var.name_prefix
  resource_group_name = var.resource_group_name
  location            = var.location

  subnet_id = module.network.subnet_id

  vm_size        = var.vm_size
  admin_username = var.vm_admin_username
  ssh_public_key = var.ssh_public_key

  acr_id           = module.registry.id
  acr_name         = module.registry.name
  acr_login_server = module.registry.login_server
  image_name       = var.image_name

  key_vault_id   = module.keyvault.key_vault_id
  key_vault_name = module.keyvault.key_vault_name

  db_password_secret_name = var.db_password_secret_name

  storage_account_id   = module.storage.storage_account_id
  storage_account_name = module.storage.storage_account_name

  pg_host     = module.database.postgresql_fqdn
  pg_database = module.database.database_name
  pg_user     = module.database.administrator_login

  tags = var.tags
}
