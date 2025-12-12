# Resource Group
resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
}

# Virtual Network
resource "azurerm_virtual_network" "vnet" {
  name                = "az104-06-vnet1"
  address_space       = ["10.60.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

# Three subnets: 10.60.0.0/24, 10.60.1.0/24, 10.60.2.0/24
resource "azurerm_subnet" "subnets" {
  count                = 3
  name                 = "subnet${count.index}"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.60.${count.index}.0/24"]
}

# NSG allow HTTP 80
resource "azurerm_network_security_group" "nsg" {
  name                = "az104-nsg"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  security_rule {
    name                       = "Allow-HTTP"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "nsg_assoc" {
  count                     = 3
  subnet_id                 = azurerm_subnet.subnets[count.index].id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

resource "azurerm_network_interface" "nic" {
  count               = 3
  name                = "az104-06-nic${count.index}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnets[count.index].id
    private_ip_address_allocation = "Static"
    private_ip_address            = "10.60.${count.index}.4"
  }
}

resource "azurerm_linux_virtual_machine" "vm" {
  count                 = 3
  name                  = "az104-06-vm${count.index}"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  size                  = var.vm_size
  admin_username        = var.admin_username
  admin_password        = var.admin_password
  disable_password_authentication = false
  network_interface_ids = [azurerm_network_interface.nic[count.index].id]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

 source_image_reference {
  publisher = "Canonical"
  offer     = "UbuntuServer"
  sku       = "18.04-LTS"
  version   = "latest"
}

}

resource "azurerm_virtual_machine_extension" "nginx" {
  count                = 3
  name                 = "nginx-ext-${count.index}"
  virtual_machine_id   = azurerm_linux_virtual_machine.vm[count.index].id
  publisher            = "Microsoft.Azure.Extensions"
  type                 = "CustomScript"
  type_handler_version = "2.0"

  settings = <<SETTINGS
{
  "commandToExecute": "bash -c 'sudo apt-get update && sudo apt-get install -y nginx && echo Hello\\ World\\ from\\ az104-06-vm${count.index} | sudo tee /var/www/html/index.html && if [ ${count.index} -eq 1 ]; then sudo mkdir -p /var/www/html/image && echo Image\\ page\\ from\\ vm1 | sudo tee /var/www/html/image/index.html; fi && if [ ${count.index} -eq 2 ]; then sudo mkdir -p /var/www/html/video && echo Video\\ page\\ from\\ vm2 | sudo tee /var/www/html/video/index.html; fi && sudo systemctl restart nginx'"
}
SETTINGS
}


# Public IP для LB
resource "azurerm_public_ip" "lb_pip" {
  name                = "az104-lbpip"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# Load Balancer
resource "azurerm_lb" "lb" {
  name                = "az104-lb"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "Standard"

  frontend_ip_configuration {
    name                 = "az104-fe"
    public_ip_address_id = azurerm_public_ip.lb_pip.id
  }
}

# Backend pool
resource "azurerm_lb_backend_address_pool" "be_pool" {
  name            = "az104-be"
  loadbalancer_id = azurerm_lb.lb.id
}

# Health probe TCP 80
resource "azurerm_lb_probe" "health_probe" {
  name            = "az104-hp"
  loadbalancer_id = azurerm_lb.lb.id
  protocol        = "Tcp"
  port            = 80
  interval_in_seconds = 5
}

resource "azurerm_lb_rule" "lbrule" {
  name                           = "az104-lbrule"
  loadbalancer_id                = azurerm_lb.lb.id
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 80
  frontend_ip_configuration_name = "az104-fe"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.be_pool.id]
  probe_id                       = azurerm_lb_probe.health_probe.id
}

resource "azurerm_network_interface_backend_address_pool_association" "lb_assoc" {
  count                   = 2                    # тільки для vm0 і vm1
  network_interface_id    = azurerm_network_interface.nic[count.index].id
  ip_configuration_name   = "internal"
  backend_address_pool_id = azurerm_lb_backend_address_pool.be_pool.id
}

# Підмережа для AppGW /27
resource "azurerm_subnet" "appgw_subnet" {
  name                 = "subnet-appgw"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.60.3.224/27"]
}

# Public IP для App Gateway
resource "azurerm_public_ip" "appgw_pip" {
  name                = "az104-gwpip"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_application_gateway" "appgw" {
  name                = "az104-appgw"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  sku {
    name     = "Standard_v2"
    tier     = "Standard_v2"
    capacity = 2
  }
  ssl_policy {
    policy_type = "Predefined"
    policy_name = "AppGwSslPolicy20220101"
  }
  gateway_ip_configuration {
    name      = "appgw-ip-config"
    subnet_id = azurerm_subnet.appgw_subnet.id
  }

  frontend_port {
    name = "http-port"
    port = 80
  }

  frontend_ip_configuration {
    name                 = "public-ip"
    public_ip_address_id = azurerm_public_ip.appgw_pip.id
  }

    # backend pool для загального трафіку (vm0 і vm1)
  backend_address_pool {
    name         = "az104-appgwbe"
    ip_addresses = ["10.60.0.4", "10.60.1.4"]
  }

  # backend pool для images (vm1)
  backend_address_pool {
    name         = "az104-imagebe"
    ip_addresses = ["10.60.1.4"]
  }

  # backend pool для videos (vm2)
  backend_address_pool {
    name         = "az104-videobe"
    ip_addresses = ["10.60.2.4"]
  }


  backend_http_settings {
    name                  = "az104-http"
    cookie_based_affinity = "Disabled"
    port                  = 80
    protocol              = "Http"
    request_timeout       = 20
  }

  http_listener {
    name                           = "az104-listener"
    frontend_ip_configuration_name = "public-ip"
    frontend_port_name             = "http-port"
    protocol                       = "Http"
  }

  # URL Path Map з /image/* і /video/*
  url_path_map {
    name                               = "az104-pathmap"
    default_backend_address_pool_name  = "az104-appgwbe"
    default_backend_http_settings_name = "az104-http"

    path_rule {
      name                       = "images"
      paths                      = ["/image/*"]
      backend_address_pool_name  = "az104-imagebe"
      backend_http_settings_name = "az104-http"
    }

    path_rule {
      name                       = "videos"
      paths                      = ["/video/*"]
      backend_address_pool_name  = "az104-videobe"
      backend_http_settings_name = "az104-http"
    }
  }

   request_routing_rule {
    name                       = "az104-gwrule"
    rule_type                  = "PathBasedRouting"
    priority                   = 10          
    http_listener_name         = "az104-listener"
    url_path_map_name          = "az104-pathmap"
    backend_address_pool_name  = "az104-appgwbe"
    backend_http_settings_name = "az104-http"
  }
}
