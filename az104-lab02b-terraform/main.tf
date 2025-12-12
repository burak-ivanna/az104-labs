terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "d3ca82cc-8b6c-45e7-ae20-942558ac112c"
}
resource "azurerm_resource_group" "az104_rg2" {
  name     = "az104-rg2"
  location = "East US"

  tags = {
    "Cost Center" = "000"
  }
}
data "azurerm_policy_definition" "require_tag" {
  display_name = "Require a tag and its value on resources"
}
resource "azurerm_resource_group_policy_assignment" "require_cost_center" {
  name                 = "Require-CostCenter-Tag"
  resource_group_id    = azurerm_resource_group.az104_rg2.id
  policy_definition_id = data.azurerm_policy_definition.require_tag.id

  parameters = jsonencode({
    tagName = {
      value = "Cost Center"
    }
    tagValue = {
      value = "000"
    }
  })
}
data "azurerm_policy_definition" "inherit_tag" {
  display_name = "Inherit a tag from the resource group if missing"
}
resource "azurerm_resource_group_policy_assignment" "inherit_cost_center" {
  name                 = "Inherit-CostCenter-Tag"
  resource_group_id    = azurerm_resource_group.az104_rg2.id
  policy_definition_id = data.azurerm_policy_definition.inherit_tag.id

  location = "eastus"

  parameters = jsonencode({
    tagName = {
      value = "Cost Center"
    }
  })

  identity {
    type = "SystemAssigned"
  }
}
resource "azurerm_management_lock" "rg_lock" {
  name       = "rg-lock"
  scope      = azurerm_resource_group.az104_rg2.id
  lock_level = "CanNotDelete"
  notes      = "Protect az104-rg2 from accidental deletion"
}

