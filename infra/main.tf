resource "random_string" "suffix" {
  length  = 5
  lower   = true
  numeric = true
  upper   = false
  special = false
}

locals {
  sfx = random_string.suffix.result
}

resource "azurerm_resource_group" "demo" {
  name     = var.resource_group_name
  location = var.location
}

data "azurerm_client_config" "current" {}
