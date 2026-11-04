# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

terraform {
  required_version = ">=1.17.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>5.11.0"
    }
    azapi = {
      source  = "azure/azapi"
      version = "~>2.13.0"
    }
  }
  backend azurerm {
    key              = "6.HPC"
    use_azuread_auth = true
  }
}

provider azurerm {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
  subscription_id     = data.terraform_remote_state.foundation.outputs.subscriptionId
  storage_use_azuread = true
}

variable resourceGroupName {
  type = string
}

variable managedIdentity {
  type = object({
    name              = string
    resourceGroupName = string
  })
}

variable networkSecurityPerimeter {
  type = object({
    name               = string
    profileName        = string
    resourceGroupName  = string
    resourceAccessMode = string
  })
}

variable virtualNetwork {
  type = object({
    name              = string
    resourceGroupName = string
    subnetName = object({
      compute     = string
      computeAPI  = string
      computePool = string
      workspace   = string
      endpoint    = string
      agent       = string
      search      = string
    })
    privateDnsZone = object({
      name              = string
      resourceGroupName = string
    })
  })
}

variable storageAccount {
  type = object({
    name              = string
    resourceGroupName = string
  })
}

variable netAppFilesVolume {
  type = object({
    enable            = bool
    name              = string
    poolName          = string
    accountName       = string
    resourceGroupName = string
  })
}

data azurerm_subscription current {}

data azurerm_client_config current {}

data terraform_remote_state foundation {
  backend = "local"
  config = {
    path = "../0.Foundation/terraform.tfstate"
  }
}

data azurerm_user_assigned_identity main {
  name                = var.managedIdentity.name
  resource_group_name = var.managedIdentity.resourceGroupName
}

data azurerm_network_security_perimeter main {
  name                = var.networkSecurityPerimeter.name
  resource_group_name = var.networkSecurityPerimeter.resourceGroupName
}

data azurerm_network_security_perimeter_profile main {
  name                          = var.networkSecurityPerimeter.profileName
  network_security_perimeter_id = data.azurerm_network_security_perimeter.main.id
}

data azurerm_virtual_network main {
  name                = var.virtualNetwork.name
  resource_group_name = var.virtualNetwork.resourceGroupName
}

data azurerm_subnet ai_compute {
  name                 = var.virtualNetwork.subnetName.compute
  resource_group_name  = data.azurerm_virtual_network.main.resource_group_name
  virtual_network_name = data.azurerm_virtual_network.main.name
}

data azurerm_subnet ai_compute_api {
  name                 = var.virtualNetwork.subnetName.computeAPI
  resource_group_name  = data.azurerm_virtual_network.main.resource_group_name
  virtual_network_name = data.azurerm_virtual_network.main.name
}

data azurerm_subnet ai_compute_pool {
  name                 = var.virtualNetwork.subnetName.computePool
  resource_group_name  = data.azurerm_virtual_network.main.resource_group_name
  virtual_network_name = data.azurerm_virtual_network.main.name
}

data azurerm_subnet ai_workspace {
  name                 = var.virtualNetwork.subnetName.workspace
  resource_group_name  = data.azurerm_virtual_network.main.resource_group_name
  virtual_network_name = data.azurerm_virtual_network.main.name
}

data azurerm_subnet ai_endpoint {
  name                 = var.virtualNetwork.subnetName.endpoint
  resource_group_name  = data.azurerm_virtual_network.main.resource_group_name
  virtual_network_name = data.azurerm_virtual_network.main.name
}

data azurerm_subnet ai_agent {
  name                 = var.virtualNetwork.subnetName.agent
  resource_group_name  = data.azurerm_virtual_network.main.resource_group_name
  virtual_network_name = data.azurerm_virtual_network.main.name
}

data azurerm_subnet ai_search {
  name                 = var.virtualNetwork.subnetName.search
  resource_group_name  = data.azurerm_virtual_network.main.resource_group_name
  virtual_network_name = data.azurerm_virtual_network.main.name
}

data azurerm_private_dns_zone storage_blob {
  name                = var.virtualNetwork.privateDnsZone.name
  resource_group_name = var.virtualNetwork.privateDnsZone.resourceGroupName
}

data azurerm_storage_account main {
  name                = var.storageAccount.name
  resource_group_name = var.storageAccount.resourceGroupName
}

data azurerm_netapp_volume main {
  count               = var.netAppFilesVolume.enable ? 1 : 0
  name                = var.netAppFilesVolume.name
  pool_name           = var.netAppFilesVolume.poolName
  account_name        = var.netAppFilesVolume.accountName
  resource_group_name = var.netAppFilesVolume.resourceGroupName
}

resource azurerm_resource_group discovery {
  name     = "${var.resourceGroupName}.Discovery"
  location = var.discovery.regionOverride.home
  tags = {
    Module = basename(path.cwd)
  }
}

resource azurerm_resource_group ai_foundry {
  count    = var.foundry.enable ? 1 : 0
  name     = "${var.resourceGroupName}.AI.Foundry"
  location = data.azurerm_virtual_network.main.location
  tags = {
    Module = basename(path.cwd)
  }
}

resource azurerm_resource_group ai_search {
  count    = var.search.enable ? 1 : 0
  name     = "${var.resourceGroupName}.AI.Search"
  location = data.azurerm_virtual_network.main.location
  tags = {
    Module = basename(path.cwd)
  }
}
