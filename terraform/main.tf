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
