terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
       version = "~> 3.112.0"
    }
  }
  required_version = ">= 1.6.0"
}

provider "azurerm" {
  features {}
  subscription_id = "d3ca82cc-8b6c-45e7-ae20-942558ac112c"

}
