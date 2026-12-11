resource "azurerm_log_analytics_workspace" "demo" {
  name                = "log-sre-demo-${local.sfx}"
  location            = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
}

resource "azurerm_application_insights" "store" {
  name                = "appi-store-${local.sfx}"
  location            = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
  workspace_id        = azurerm_log_analytics_workspace.demo.id
  application_type    = "Node.JS"
}

resource "azurerm_monitor_scheduled_query_rules_alert_v2" "store_exceptions" {
  name                 = "alert-store-exceptions"
  location             = azurerm_resource_group.demo.location
  resource_group_name  = azurerm_resource_group.demo.name
  scopes               = [azurerm_log_analytics_workspace.demo.id]
  description          = "The store app logged an exception."
  severity             = 2
  evaluation_frequency = "PT1M"
  window_duration      = "PT5M"
  enabled              = true

  auto_mitigation_enabled = true
  skip_query_validation   = true

  criteria {
    query                   = "AppExceptions | where AppRoleName == \"store-app\""
    time_aggregation_method = "Count"
    operator                = "GreaterThan"
    threshold               = 0

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }
}
