output "resource_group_name" {
  value = azurerm_resource_group.demo.name
}

output "app_name" {
  value = azurerm_linux_web_app.store.name
}

output "app_url" {
  value = "https://${azurerm_linux_web_app.store.default_hostname}"
}

output "log_analytics_workspace_id" {
  value = azurerm_log_analytics_workspace.demo.workspace_id
}

output "app_insights_name" {
  value = azurerm_application_insights.store.name
}

output "alert_rule_name" {
  value = azurerm_monitor_scheduled_query_rules_alert_v2.store_exceptions.name
}

output "github_repository" {
  value = var.github_repository
}

output "sre_agent_name" {
  value = var.sre_agent_enabled ? azapi_resource.sre_agent[0].name : ""
}

output "sre_agent_endpoint" {
  value = var.sre_agent_enabled ? azapi_resource.sre_agent[0].output.properties.agentEndpoint : ""
}
