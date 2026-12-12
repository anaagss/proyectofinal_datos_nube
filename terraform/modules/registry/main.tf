data "azurerm_client_config" "current" {}

# Sufijo estable (derivado de la suscripcion): el nombre del registro NO cambia entre
# un destroy y el siguiente apply, asi no hay que actualizar nada a mano en GitHub.
locals {
  suffix = substr(md5(data.azurerm_client_config.current.subscription_id), 0, 5)
}

resource "azurerm_container_registry" "this" {
  name                = "${var.project}acr${var.environment}${local.suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "Basic"
  admin_enabled       = false
}

resource "azurerm_role_assignment" "push" {
  for_each             = toset(var.acr_push_principal_ids)
  scope                = azurerm_container_registry.this.id
  role_definition_name = "AcrPush"
  principal_id         = each.value
}