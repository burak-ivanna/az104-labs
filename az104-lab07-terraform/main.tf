resource "azurerm_resource_group" "rg" {
  name     = "az104-rg7"
  location = "Norway East"
}
resource "random_string" "suffix" {
  length  = 6
  upper   = false
  lower   = true
  numeric = true
  special = false
}
resource "azurerm_storage_account" "sa" {
  name                     = "az104lab07sa${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "GRS"

  allow_nested_items_to_be_public = false

   network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]
    ip_rules = []
    virtual_network_subnet_ids = [
      azurerm_subnet.default.id
    ]
  }

}


resource "azurerm_storage_management_policy" "lifecycle" {
  storage_account_id = azurerm_storage_account.sa.id

  rule {
    name    = "Movetocool"
    enabled = true

    filters {
      blob_types = ["blockBlob"]
      prefix_match = [
        "data/",
      ]
    }

    actions {
      base_blob {
        tier_to_cool_after_days_since_modification_greater_than = 30
      }
    }
  }
}

resource "azurerm_storage_container" "data" {
  name                  = "data"
  storage_account_id    = azurerm_storage_account.sa.id
  container_access_type = "private"
}

resource "azurerm_storage_blob" "test_blob" {
  name                   = "securitytest/samplefile.txt"
  storage_account_name   = azurerm_storage_account.sa.name
  storage_container_name = azurerm_storage_container.data.name
  type                   = "Block"       
  source                 = "${path.module}/samplefile.txt"
  access_tier            = "Hot"        
}

data "azurerm_storage_account_sas" "blob_sas" {
  connection_string = azurerm_storage_account.sa.primary_connection_string

  https_only = true
  start  = timeadd(timestamp(), "-24h")
  expiry = timeadd(timestamp(), "24h")

  resource_types {
    service   = false
    container = false
    object    = true
  }

  services {
    blob  = true
    file  = false
    queue = false
    table = false
  }

  permissions {
    read    = true
    add     = false
    create  = false
    write   = false
    delete  = false
    list    = false
    update  = false
    process = false
    tag     = false
    filter  = false
  }
}

output "blob_sas_url" {
  value     = "${azurerm_storage_blob.test_blob.url}?${data.azurerm_storage_account_sas.blob_sas.sas}"
  sensitive = true
}

resource "azurerm_storage_share" "share1" {
  name                 = "share1"
  storage_account_name = azurerm_storage_account.sa.name
  quota                = 50  # GB
}

resource "azurerm_virtual_network" "vnet1" {
  name                = "vnet1"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}


resource "azurerm_subnet" "default" {
  name                 = "default"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet1.name
  address_prefixes     = ["10.0.1.0/24"]

  service_endpoints = ["Microsoft.Storage"]
}

