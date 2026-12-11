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
  features {
    key_vault {
      purge_soft_delete_on_destroy = true
    }
  }
}

locals {
  prefix = "${var.project}-${var.environment}"
  tags = {
    proyecto   = "bicicleta-compartida"
    entorno    = var.environment
    gestionado = "terraform"
  }
}

# Identidad del pipeline (creada a mano, ver README). Se lee para darle AcrPush.
data "azurerm_user_assigned_identity" "pipeline" {
  name                = "id-github-actions"
  resource_group_name = "rg-tfstate"
}

resource "azurerm_resource_group" "main" {
  name     = "rg-${local.prefix}"
  location = var.location
  tags     = local.tags
}

module "network" {
  source              = "./modules/network"
  vnet_name           = "vnet-${local.prefix}"
  subnet_name         = "snet-vm"
  nsg_name            = "nsg-${local.prefix}"
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  allowed_ips         = var.allowed_ips
}

module "registry" {
  source                 = "./modules/registry"
  project                = var.project
  environment            = var.environment
  location               = var.location
  resource_group_name    = azurerm_resource_group.main.name
  acr_push_principal_ids = [data.azurerm_user_assigned_identity.pipeline.principal_id]
}

module "storage" {
  source              = "./modules/storage"
  project             = var.project
  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.tags
}

module "keyvault" {
  source              = "./modules/keyvault"
  name_prefix         = local.prefix
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.tags
}

module "database" {
  source                 = "./modules/database"
  name_prefix            = local.prefix
  location               = coalesce(var.db_location, var.location)
  resource_group_name    = azurerm_resource_group.main.name
  administrator_password = module.keyvault.db_password
  allowed_ips            = var.allowed_ips
  sku_name               = var.db_sku_name
  tags                   = local.tags
}

module "compute" {
  source               = "./modules/compute"
  name_prefix          = local.prefix
  resource_group_name  = azurerm_resource_group.main.name
  location             = var.location
  subnet_id            = module.network.subnet_id
  vm_size              = var.vm_size
  ssh_public_key       = var.ssh_public_key
  acr_id               = module.registry.id
  acr_name             = module.registry.name
  acr_login_server     = module.registry.login_server
  key_vault_id         = module.keyvault.id
  key_vault_name       = module.keyvault.name
  storage_account_id   = module.storage.id
  storage_account_name = module.storage.name
  pg_host              = module.database.fqdn
  pg_database          = module.database.database_name
  pg_user              = module.database.admin_username
  tags                 = local.tags
}

# La regla de firewall de la VM va aquí (y no en el módulo database) para no crear un
# ciclo: compute necesita el host de la base de datos y la regla necesita la IP de la VM.
resource "azurerm_postgresql_flexible_server_firewall_rule" "vm" {
  name             = "vm-etl"
  server_id        = module.database.server_id
  start_ip_address = module.compute.public_ip
  end_ip_address   = module.compute.public_ip
}
