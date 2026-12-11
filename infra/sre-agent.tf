resource "azurerm_user_assigned_identity" "sre_agent" {
  count               = var.sre_agent_enabled ? 1 : 0
  name                = "id-sre-agent-${local.sfx}"
  location            = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
}

resource "azapi_resource" "sre_agent" {
  count                     = var.sre_agent_enabled ? 1 : 0
  type                      = "Microsoft.App/agents@2025-05-01-preview"
  name                      = "sre-agent-demo-${local.sfx}"
  location                  = azurerm_resource_group.demo.location
  parent_id                 = azurerm_resource_group.demo.id
  schema_validation_enabled = false

  identity {
    type         = "SystemAssigned, UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.sre_agent[0].id]
  }

  body = {
    properties = {
      knowledgeGraphConfiguration = {
        identity         = azurerm_user_assigned_identity.sre_agent[0].id
        managedResources = [azurerm_resource_group.demo.id]
      }
      actionConfiguration = {
        accessLevel = "Low"
        identity    = azurerm_user_assigned_identity.sre_agent[0].id
        mode        = "Review"
      }
      logConfiguration = {
        applicationInsightsConfiguration = {
          appId            = azurerm_application_insights.store.app_id
          connectionString = azurerm_application_insights.store.connection_string
        }
      }
      upgradeChannel        = var.sre_agent_upgrade_channel
      monthlyAgentUnitLimit = var.sre_agent_monthly_unit_limit
      defaultModel = {
        provider = "Anthropic"
        name     = "Automatic"
      }
    }
  }

  response_export_values = ["properties.agentEndpoint"]
}

resource "azurerm_role_assignment" "sre_uami_reader" {
  count                            = var.sre_agent_enabled ? 1 : 0
  scope                            = azurerm_resource_group.demo.id
  role_definition_name             = "Reader"
  principal_id                     = azurerm_user_assigned_identity.sre_agent[0].principal_id
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "sre_uami_log_reader" {
  count                            = var.sre_agent_enabled ? 1 : 0
  scope                            = azurerm_resource_group.demo.id
  role_definition_name             = "Log Analytics Reader"
  principal_id                     = azurerm_user_assigned_identity.sre_agent[0].principal_id
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "sre_uami_monitoring_reader" {
  count                            = var.sre_agent_enabled ? 1 : 0
  scope                            = azurerm_resource_group.demo.id
  role_definition_name             = "Monitoring Reader"
  principal_id                     = azurerm_user_assigned_identity.sre_agent[0].principal_id
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "sre_system_reader" {
  count                            = var.sre_agent_enabled ? 1 : 0
  scope                            = azurerm_resource_group.demo.id
  role_definition_name             = "Reader"
  principal_id                     = azapi_resource.sre_agent[0].identity[0].principal_id
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "sre_system_log_reader" {
  count                            = var.sre_agent_enabled ? 1 : 0
  scope                            = azurerm_resource_group.demo.id
  role_definition_name             = "Log Analytics Reader"
  principal_id                     = azapi_resource.sre_agent[0].identity[0].principal_id
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "sre_admin_user" {
  count              = var.sre_agent_enabled ? 1 : 0
  scope              = azapi_resource.sre_agent[0].id
  role_definition_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/e79298df-d852-4c6d-84f9-5d13249d1e55"
  principal_id       = data.azurerm_client_config.current.object_id
}

resource "azurerm_role_assignment" "sre_admin_uami" {
  count                            = var.sre_agent_enabled ? 1 : 0
  scope                            = azapi_resource.sre_agent[0].id
  role_definition_id               = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/e79298df-d852-4c6d-84f9-5d13249d1e55"
  principal_id                     = azurerm_user_assigned_identity.sre_agent[0].principal_id
  skip_service_principal_aad_check = true
}
