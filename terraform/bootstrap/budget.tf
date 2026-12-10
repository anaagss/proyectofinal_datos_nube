variable "alert_emails" {
  description = "Correos que reciben la alerta de presupuesto"
  type        = list(string)
}

variable "budget_amount" {
  description = "Presupuesto mensual en la moneda de la suscripción"
  type        = number
  default     = 80
}

resource "azurerm_consumption_budget_subscription" "mensual" {
  name            = "presupuesto-mensual"
  subscription_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}"
  amount          = var.budget_amount
  time_grain      = "Monthly"

  time_period {
    start_date = "2026-12-01T00:00:00Z"
  }

  dynamic "notification" {
    for_each = [50, 80, 100]
    content {
      enabled        = true
      threshold      = notification.value
      operator       = "GreaterThan"
      threshold_type = "Actual"
      contact_emails = var.alert_emails
    }
  }
}
