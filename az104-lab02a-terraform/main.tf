terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.48.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "d3ca82cc-8b6c-45e7-ae20-942558ac112c"
}

provider "azuread" {
  tenant_id = "4fac4bdb-c7f9-49c3-b7c0-98f5b17cc6c7"
}

resource "azurerm_management_group" "az104_mg1" {
  name         = "az104-mg1"
  display_name = "az104-mg1"
}

resource "azuread_group" "helpdesk" {
  display_name     = "helpdesk"
  security_enabled = true
  mail_enabled     = false
}

data "azurerm_role_definition" "vm_contributor" {
  name  = "Virtual Machine Contributor"
  scope = azurerm_management_group.az104_mg1.id
}

resource "azurerm_role_assignment" "helpdesk_vm_contributor" {
  scope              = azurerm_management_group.az104_mg1.id
  role_definition_id = data.azurerm_role_definition.vm_contributor.id
  principal_id       = azuread_group.helpdesk.id
}


resource "azurerm_role_definition" "custom_support_request" {
  name        = "Custom Support Request"
  scope       = azurerm_management_group.az104_mg1.id
  description = "A custom contributor role for support requests."

  permissions {
    actions = [
      "Microsoft.Compute/*",
      "Microsoft.Support/*"
    ]

    not_actions = [
      "Microsoft.Support/register/action"
    ]
  }

  assignable_scopes = [
    azurerm_management_group.az104_mg1.id
  ]
}


resource "azurerm_role_assignment" "helpdesk_custom_support" {
  scope              = azurerm_management_group.az104_mg1.id
  role_definition_id = "/providers/Microsoft.Authorization/roleDefinitions/e8f0d8d6-2035-4aa9-ab7f-4733ba11dad2"
  principal_id       = azuread_group.helpdesk.id
}
