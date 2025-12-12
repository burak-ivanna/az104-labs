variable "resource_group_name" {
  type    = string
  default = "az104-rg6"
}

variable "location" {
  type    = string
  default = "Norway East"
}

variable "admin_username" {
  type    = string
  default = "azureuser"
}

variable "admin_password" {
  type      = string
  sensitive = true
}

variable "vm_size" {
  type    = string
  default = "Standard_A1_v2"
}
