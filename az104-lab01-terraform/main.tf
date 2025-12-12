terraform {
  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.48.0"
    }
  }
}

provider "azuread" {
  tenant_id = "4fac4bdb-c7f9-49c3-b7c0-98f5b17cc6c7"
}
resource "azuread_user" "az104_user1" {
  user_principal_name = "az104-user1@ni28102019gmail.onmicrosoft.com"
  display_name        = "az104-user1"
  mail_nickname       = "az104-user1"

  password            = "P@ssw0rd1234!"
  force_password_change = true

  job_title   = "IT Lab Administrator"
  department  = "IT"
  usage_location = "US"
  account_enabled = true
}
resource "azuread_user" "guest_user" {
  user_principal_name = "guest1@ni28102019gmail.onmicrosoft.com"
  display_name = "Guest User 1"
  mail_nickname       = "guest-lab-user"

  password            = "P@ssw0rd1234!"
  force_password_change = true

  job_title   = "IT Lab Administrator"
  department  = "IT"
  usage_location = "US"
  account_enabled = true
}
resource "azuread_group" "it_lab_admins" {
  display_name     = "IT Lab Administrators"
  description      = "Administrators that manage the IT lab"
  security_enabled = true
  mail_enabled     = false
}
resource "azuread_group_member" "it_lab_admins_user1" {
  group_object_id  = azuread_group.it_lab_admins.id
  member_object_id = azuread_user.az104_user1.id
}

resource "azuread_group_member" "it_lab_admins_guest" {
  group_object_id  = azuread_group.it_lab_admins.id
  member_object_id = azuread_user.guest_user.id
}

