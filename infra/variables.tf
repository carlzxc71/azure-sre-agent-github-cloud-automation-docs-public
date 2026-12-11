variable "location" {
  type    = string
  default = "swedencentral"
}

variable "resource_group_name" {
  type    = string
  default = "rg-sre-agent-demo"
}

variable "github_repository" {
  type        = string
  description = "Demo repository as owner/name."

  validation {
    condition     = can(regex("^[A-Za-z0-9-]+/[A-Za-z0-9._-]+$", var.github_repository))
    error_message = "github_repository must look like owner/name."
  }
}

variable "sre_agent_enabled" {
  type    = bool
  default = true
}

variable "sre_agent_monthly_unit_limit" {
  type    = number
  default = 1000

  validation {
    condition     = var.sre_agent_monthly_unit_limit >= 500 && var.sre_agent_monthly_unit_limit <= 1000000
    error_message = "sre_agent_monthly_unit_limit must be from 500 to 1,000,000."
  }
}

variable "sre_agent_upgrade_channel" {
  type    = string
  default = "Preview"

  validation {
    condition     = contains(["Preview", "Stable"], var.sre_agent_upgrade_channel)
    error_message = "sre_agent_upgrade_channel must be Preview or Stable."
  }
}

variable "app_service_sku" {
  type    = string
  default = "B1"
}
