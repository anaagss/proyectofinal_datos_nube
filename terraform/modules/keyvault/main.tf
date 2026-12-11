data "azurerm_client_config" "current" {}

# Un Key Vault eliminado queda en borrado temporal y bloquea su nombre durante días.
# El sufijo aleatorio evita ese choque entre un destroy y el siguiente apply.
resource "random_string" "sufijo" {
  length  = 6
  upper   = false
  special = false
}

resource "azurerm_key_vault" "this" {
  name                = "kv-${var.name_prefix}-${random_string.sufijo.result}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"
  tags                = var.tags

  # Permisos con roles (RBAC), no con directivas de acceso.
  rbac_authorization_enabled = true

  soft_delete_retention_days = 7
  purge_protection_enabled   = false
}

# La identidad que ejecuta Terraform (el pipeline) gestiona los secretos.
resource "azurerm_role_assignment" "terraform_officer" {
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

# Los roles tardan en propagarse; sin esta espera, crear el secreto da 403 a veces.
resource "time_sleep" "esperar_roles" {
  depends_on      = [azurerm_role_assignment.terraform_officer]
  create_duration = "60s"
}

# La contraseña nace aquí y nunca se escribe en el código ni en el repositorio.
# (Queda en el estado remoto, que es privado.) Sin símbolos: segura en shell y en URLs.
resource "random_password" "db" {
  length      = 32
  special     = false
  min_upper   = 1
  min_lower   = 1
  min_numeric = 1
}

resource "azurerm_key_vault_secret" "db_password" {
  name         = var.secret_name
  value        = random_password.db.result
  key_vault_id = azurerm_key_vault.this.id

  depends_on = [time_sleep.esperar_roles]
}
