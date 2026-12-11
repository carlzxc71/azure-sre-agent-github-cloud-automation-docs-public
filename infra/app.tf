resource "azurerm_service_plan" "demo" {
  name                = "asp-sre-demo-${local.sfx}"
  location            = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
  os_type             = "Linux"
  sku_name            = var.app_service_sku
}

resource "azurerm_linux_web_app" "store" {
  name                = "app-store-${local.sfx}"
  location            = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
  service_plan_id     = azurerm_service_plan.demo.id
  https_only          = true

  site_config {
    always_on                         = true
    app_command_line                  = "node dist/server.js"
    health_check_path                 = "/healthz"
    health_check_eviction_time_in_min = 2

    application_stack {
      node_version = "22-lts"
    }
  }

  app_settings = {
    APPLICATIONINSIGHTS_CONNECTION_STRING = azurerm_application_insights.store.connection_string
    OTEL_SERVICE_NAME                     = "store-app"
    SCM_DO_BUILD_DURING_DEPLOYMENT        = "false"
  }
}
