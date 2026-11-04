# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

###################################################################################
# Storage (https://learn.microsoft.com/azure/storage/common/storage-introduction) #
###################################################################################

variable storageAccounts {
  type = list(object({
    enable               = bool
    region               = string
    name                 = string
    type                 = string
    tier                 = string
    redundancy           = string
    enableHttpsOnly      = bool
    enableBlobNfsV3      = bool
    enableLargeFileShare = bool
    privateEndpointTypes = list(string)
    blobContainers = list(object({
      enable = bool
      name   = string
    }))
    fileShares = list(object({
      enable         = bool
      name           = string
      sizeGB         = number
      accessTier     = string
      accessProtocol = string
    }))
    corsRules = list(object({
      allowedOrigins = list(string)
      allowedMethods = list(string)
      allowedHeaders = list(string)
      exposedHeaders = list(string)
      maxAgeSeconds  = number
    }))
    extendedZone = object({
      enable = bool
    })
  }))
}

locals {
  storageAccounts = [
    for storageAccount in var.storageAccounts : merge(storageAccount, {
      id = "/subscriptions/${data.azurerm_subscription.current.subscription_id}/resourceGroups/${var.resourceGroupName}/providers/Microsoft.Storage/storageAccounts/${storageAccount.name}"
      resourceGroup = {
        name     = var.resourceGroupName
        location = storageAccount.extendedZone.enable && var.virtualNetwork.extendedZone.enable ? var.virtualNetwork.extendedZone.location : storageAccount.region != "" ? storageAccount.region : data.azurerm_virtual_network.main.location
      }
      extendedZone = {
        name = storageAccount.extendedZone.enable && var.virtualNetwork.extendedZone.enable ? var.virtualNetwork.extendedZone.name : null
      }
    }) if storageAccount.enable
  ]
  privateEndpoints = flatten([
    for storageAccount in local.storageAccounts : [
      for privateEndpointType in storageAccount.privateEndpointTypes : {
        key            = "${storageAccount.name}-${privateEndpointType}"
        type           = privateEndpointType
        storageAccount = storageAccount
        subnetId       = storageAccount.region != "" ? "/subscriptions/${data.azurerm_subscription.current.subscription_id}/resourceGroups/HPC.Network.${storageAccount.region}/providers/Microsoft.Network/virtualNetworks/${var.virtualNetwork.name}/subnets/${var.virtualNetwork.subnetName}" : data.azurerm_subnet.storage.id
        dnsZone = {
          id = "${data.azurerm_resource_group.dns.id}/providers/Microsoft.Network/privateDnsZones/privatelink.${privateEndpointType}.core.windows.net"
        }
      }
    ]
  ])
  blobContainers = flatten([
    for storageAccount in local.storageAccounts : [
      for blobContainer in storageAccount.blobContainers : merge(blobContainer, {
        key            = "${storageAccount.name}-${blobContainer.name}"
        storageAccount = storageAccount
      }) if blobContainer.enable
    ]
  ])
  fileShares = flatten([
    for storageAccount in local.storageAccounts : [
      for fileShare in storageAccount.fileShares : merge(fileShare, {
        key            = "${storageAccount.name}-${fileShare.name}"
        storageAccount = storageAccount
      }) if fileShare.enable
    ]
  ])
}

resource azurerm_role_assignment storage_blob_owner {
  for_each = {
    for storageAccount in local.storageAccounts : storageAccount.name => storageAccount
  }
  role_definition_name = "Storage Blob Data Owner" # https://learn.microsoft.com/azure/role-based-access-control/built-in-roles/storage#storage-blob-data-owner
  principal_id         = data.azurerm_client_config.current.object_id
  scope                = each.value.id
  depends_on = [
    azurerm_storage_account.main
  ]
}

resource azurerm_role_assignment storage_blob_contributor {
  for_each = {
    for storageAccount in local.storageAccounts : storageAccount.name => storageAccount
  }
  role_definition_name = "Storage Blob Data Contributor" # https://learn.microsoft.com/azure/role-based-access-control/built-in-roles/storage#storage-blob-data-contributor
  principal_id         = data.azurerm_user_assigned_identity.main.principal_id
  scope                = each.value.id
  depends_on = [
    azurerm_storage_account.main
  ]
}

resource azurerm_role_assignment storage_share_contributor {
  for_each = {
    for storageAccount in local.storageAccounts : storageAccount.name => storageAccount
  }
  role_definition_name = "Storage DataShare Contributor" # https://learn.microsoft.com/azure/role-based-access-control/built-in-roles/storage#storage-datashare-contributor
  principal_id         = data.azurerm_user_assigned_identity.main.principal_id
  scope                = each.value.id
  depends_on = [
    azurerm_storage_account.main
  ]
}

resource time_sleep storage_rbac {
  for_each = {
    for storageAccount in local.storageAccounts : storageAccount.name => storageAccount
  }
  create_duration = "30s"
  depends_on = [
    azurerm_role_assignment.storage_blob_owner,
    azurerm_role_assignment.storage_blob_contributor,
    azurerm_role_assignment.storage_share_contributor
  ]
}

resource azurerm_storage_account main {
  for_each = {
    for storageAccount in local.storageAccounts : storageAccount.name => storageAccount
  }
  name                            = each.value.name
  resource_group_name             = each.value.resourceGroup.name
  location                        = each.value.region != "" ? each.value.region : each.value.resourceGroup.location
  edge_zone                       = each.value.extendedZone.name
  account_kind                    = each.value.type
  account_tier                    = each.value.tier
  account_replication_type        = each.value.redundancy
  https_traffic_only_enabled      = each.value.enableHttpsOnly
  is_hns_enabled                  = each.value.enableBlobNfsV3
  nfsv3_enabled                   = each.value.enableBlobNfsV3
  large_file_share_enabled        = each.value.enableLargeFileShare ? true : null
  public_network_access           = "SecuredByPerimeter"
  shared_access_key_enabled       = false
  allow_nested_items_to_be_public = false
  identity {
    type = "UserAssigned"
    identity_ids = [
      data.azurerm_user_assigned_identity.main.id
    ]
  }
  network_rules {
    default_action = "Deny"
    private_link_access {
      endpoint_resource_id = "/subscriptions/${data.azurerm_subscription.current.subscription_id}/providers/Microsoft.Security/datascanners/storageDataScanner"
    }
  }
  blob_properties {
    dynamic cors_rule {
      for_each = each.value.corsRules
      content {
        allowed_origins    = cors_rule.value["allowedOrigins"]
        allowed_methods    = cors_rule.value["allowedMethods"]
        allowed_headers    = cors_rule.value["allowedHeaders"]
        exposed_headers    = cors_rule.value["exposedHeaders"]
        max_age_in_seconds = cors_rule.value["maxAgeSeconds"]
      }
    }
  }
  depends_on = [
    azurerm_resource_group.storage
  ]
}

resource azurerm_storage_container main {
  for_each = {
    for blobContainer in local.blobContainers : blobContainer.key => blobContainer
  }
  name               = each.value.name
  storage_account_id = each.value.storageAccount.id
  depends_on = [
    time_sleep.storage_rbac
  ]
}

resource azurerm_storage_share main {
  for_each = {
    for fileShare in local.fileShares : fileShare.key => fileShare
  }
  name               = each.value.name
  access_tier        = each.value.accessTier
  enabled_protocol   = each.value.accessProtocol
  storage_account_id = each.value.storageAccount.id
  quota              = each.value.sizeGB
  depends_on = [
    time_sleep.storage_rbac
  ]
}

resource azurerm_network_security_perimeter_association storage {
  for_each = {
    for storageAccount in local.storageAccounts : storageAccount.name => storageAccount
  }
  name                                  = "${each.value.name}-storage"
  resource_id                           = azurerm_storage_account.main[each.value.name].id
  network_security_perimeter_profile_id = data.azurerm_network_security_perimeter_profile.main.id
  access_mode                           = var.networkSecurityPerimeter.resourceAccessMode
}

resource azurerm_private_endpoint storage {
  for_each = {
    for privateEndpoint in local.privateEndpoints : privateEndpoint.key => privateEndpoint
  }
  name                = each.value.key
  resource_group_name = each.value.storageAccount.resourceGroup.name
  location            = each.value.storageAccount.resourceGroup.location
  edge_zone           = each.value.storageAccount.extendedZone.name != "" ? each.value.storageAccount.extendedZone.name : null
  subnet_id           = each.value.subnetId
  private_service_connection {
    name                           = basename(each.value.storageAccount.id)
    private_connection_resource_id = each.value.storageAccount.id
    is_manual_connection           = false
    subresource_names = [
      each.value.type
    ]
  }
  private_dns_zone_group {
    name = basename(each.value.storageAccount.id)
    private_dns_zone_ids = [
      each.value.dnsZone.id
    ]
  }
  depends_on = [
    azurerm_storage_account.main
  ]
}

output storageAccounts {
  value = [
    for storageAccount in azurerm_storage_account.main : {
      name         = storageAccount.name
      location     = storageAccount.primary_location
      blobEndpoint = storageAccount.primary_blob_endpoint
      fileEndpoint = storageAccount.primary_file_endpoint
    }
  ]
}
