# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

###############################################################################
# Microsoft Discovery (https://learn.microsoft.com/azure/microsoft-discovery) #
###############################################################################

variable discovery {
  type = object({
    enable = bool
    superComputers = list(object({
      enable = bool
      name   = string
      systemPool = object({
        size = string
      })
      nodePools = list(object({
        enable = bool
        name   = string
        machine = object({
          size     = string
          priority = string
          maxCount = number
        })
        osDisk = object({
          sizeGB = number
          imageCacheThreshold = object({
            lowerPercent = number
            upperPercent = number
          })
        })
      }))
      workspaces = list(object({
        enable = bool
        name   = string
        chatModels = list(object({
          enable = bool
          format = string
          name   = string
        }))
        projects = list(object({
          enable = bool
          name   = string
        }))
      }))
      udrOutbound = object({
        enable = bool
      })
    }))
  })
}

locals {
  discoveryNodePools = flatten([
    for superComputer in var.discovery.superComputers : [
      for nodePool in superComputer.nodePools : merge(nodePool, {
        parentId = azapi_resource.discovery_compute[superComputer.name].id
        location = azapi_resource.discovery_compute[superComputer.name].location
      }) if nodePool.enable
    ] if superComputer.enable && var.discovery.enable
  ])
  discoveryWorkspaces = flatten([
    for superComputer in var.discovery.superComputers : [
      for workspace in superComputer.workspaces : merge(workspace, {
        parentId          = azurerm_resource_group.ai_discovery[0].id
        resourceGroupName = azurerm_resource_group.ai_discovery[0].name
        location          = azurerm_resource_group.ai_discovery[0].location
        superComputerId   = azapi_resource.discovery_compute[superComputer.name].id
      }) if workspace.enable
    ] if superComputer.enable && var.discovery.enable
  ])
  discoveryWorkspaceChatModels = flatten([
    for superComputer in var.discovery.superComputers : [
      for workspace in superComputer.workspaces : [
        for chatModel in workspace.chatModels : merge(chatModel, {
          parentId = azapi_resource.discovery_workspace[workspace.name].id
          location = azapi_resource.discovery_workspace[workspace.name].location
        }) if chatModel.enable
      ] if workspace.enable
    ] if superComputer.enable && var.discovery.enable
  ])
  discoveryWorkspaceProjects = flatten([
    for superComputer in var.discovery.superComputers : [
      for workspace in superComputer.workspaces : [
        for project in workspace.projects : merge(project, {
          parentId = azapi_resource.discovery_workspace[workspace.name].id
          location = azapi_resource.discovery_workspace[workspace.name].location
        }) if project.enable
      ] if workspace.enable
    ] if superComputer.enable && var.discovery.enable
  ])
}

resource azurerm_role_assignment discovery_contributor {
  count                = var.discovery.enable ? 1 : 0
  role_definition_name = "Microsoft Discovery Platform Contributor (Preview)"
  principal_id         = data.azurerm_user_assigned_identity.main.principal_id
  scope                = azurerm_resource_group.ai_discovery[0].id
}

resource azurerm_role_assignment discovery_workspace_foundry_user {
  for_each = {
    for workspace in local.discoveryWorkspaces : workspace.name => workspace
  }
  role_definition_name = "Foundry User"
  principal_id         = data.azurerm_client_config.current.object_id
  scope                = "/subscriptions/${data.azurerm_subscription.current.subscription_id}/resourceGroups/${azapi_resource.discovery_workspace[each.value.name].output.properties.managedResourceGroup}"
}

resource azapi_resource discovery_compute {
  for_each = {
    for superComputer in var.discovery.superComputers : superComputer.name => superComputer if superComputer.enable && var.discovery.enable
  }
  name      = each.value.name
  type      = "Microsoft.Discovery/supercomputers@2026-06-01"
  parent_id = azurerm_resource_group.ai_discovery[0].id
  location  = azurerm_resource_group.ai_discovery[0].location
  body = {
    properties = {
      identities = {
        clusterIdentity = {
          id = data.azurerm_user_assigned_identity.main.id
        }
        kubeletIdentity = {
          id = data.azurerm_user_assigned_identity.main.id
        }
        workloadIdentities = {
          "${data.azurerm_user_assigned_identity.main.id}" = {}
        }
      }
      subnetId     = data.azurerm_subnet.ai_discovery_compute.id
      systemSku    = each.value.systemPool.size
      outboundType = each.value.udrOutbound.enable ? "UserDefinedRouting" : "LoadBalancer"
    }
  }
  schema_validation_enabled = false
}

resource azapi_resource discovery_compute_pool {
  for_each = {
    for nodePool in local.discoveryNodePools : nodePool.name => nodePool
  }
  name      = each.value.name
  type      = "Microsoft.Discovery/supercomputers/nodePools@2026-06-01"
  parent_id = each.value.parentId
  location  = each.value.location
  body = {
    properties = {
      vmSize                   = each.value.machine.size
      subnetId                 = data.azurerm_subnet.ai_discovery_compute_pool.id
      maxNodeCount             = each.value.machine.maxCount
      scaleSetPriority         = each.value.machine.priority
      osDiskSizeGb             = each.value.osDisk.sizeGB
      imageCacheLowerThreshold = each.value.osDisk.imageCacheThreshold.lowerPercent
      imageCacheUpperThreshold = each.value.osDisk.imageCacheThreshold.upperPercent
    }
  }
  schema_validation_enabled = false
}

resource azapi_resource discovery_workspace {
  for_each = {
    for workspace in local.discoveryWorkspaces : workspace.name => workspace
  }
  name      = each.value.name
  type      = "Microsoft.Discovery/workspaces@2026-06-01"
  parent_id = each.value.parentId
  location  = each.value.location
  body = {
    properties = {
      workspaceIdentity = {
        id = data.azurerm_user_assigned_identity.main.id
      }
      supercomputerIds = [
        "${each.value.superComputerId}"
      ]
      privateEndpointSubnetId = data.azurerm_subnet.ai_discovery.id
      workspaceSubnetId       = data.azurerm_subnet.ai_workspace.id
      agentSubnetId           = data.azurerm_subnet.ai_agent.id
      publicNetworkAccess     = "Disabled"
    }
  }
  response_export_values = [
    "properties.managedResourceGroup"
  ]
  schema_validation_enabled = false
  timeouts {
    create = "60m"
    update = "60m"
    delete = "60m"
  }
}

resource azapi_resource discovery_workspace_chat_model {
  for_each = {
    for chatModel in local.discoveryWorkspaceChatModels : chatModel.name => chatModel
  }
  name      = replace(each.value.name, ".", "-")
  type      = "Microsoft.Discovery/workspaces/chatModelDeployments@2026-06-01"
  parent_id = each.value.parentId
  location  = each.value.location
  body = {
    properties = {
      modelFormat = each.value.format
      modelName   = each.value.name
    }
  }
  schema_validation_enabled = false
}

resource azapi_resource discovery_workspace_storage_container {
  for_each = {
    for project in local.discoveryWorkspaceProjects : project.name => project
  }
  name      = each.value.name
  type      = "Microsoft.Discovery/storageContainers@2026-06-01"
  parent_id = azurerm_resource_group.ai_discovery[0].id
  location  = azurerm_resource_group.ai_discovery[0].location
  body = {
    properties = {
      storageStore = {
        storageAccountId = data.azurerm_storage_account.discovery.id
        kind             = "AzureStorageBlob"
      }
    }
  }
  schema_validation_enabled = false
}

resource azapi_resource discovery_workspace_project {
  for_each = {
    for project in local.discoveryWorkspaceProjects : project.name => project
  }
  name      = each.value.name
  type      = "Microsoft.Discovery/workspaces/projects@2026-06-01"
  parent_id = each.value.parentId
  location  = each.value.location
  body = {
    properties = {
      storageContainerIds = [
        azapi_resource.discovery_workspace_storage_container[each.value.name].id
      ]
    }
  }
  schema_validation_enabled = false
  depends_on = [
    azapi_resource.discovery_workspace_chat_model
  ]
  timeouts {
    create = "60m"
    update = "60m"
    delete = "60m"
  }
}

# #############################################################################################
# Private Endpoint (https://learn.microsoft.com/azure/private-link/private-endpoint-overview) #
# #############################################################################################

resource azurerm_private_dns_zone discovery_workspace {
  count               = var.discovery.enable ? 1 : 0
  name                = "privatelink.workspace.discovery.azure.com"
  resource_group_name = azurerm_resource_group.ai_discovery[0].name
}

resource azurerm_private_dns_zone discovery_bookshelf {
  count               = var.discovery.enable ? 1 : 0
  name                = "privatelink.bookshelf.discovery.azure.com"
  resource_group_name = azurerm_resource_group.ai_discovery[0].name
}

resource azurerm_private_dns_zone_virtual_network_link discovery_workspace {
  count                 = var.discovery.enable ? 1 : 0
  name                  = "discovery-workspace"
  resource_group_name   = azurerm_private_dns_zone.discovery_workspace[0].resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.discovery_workspace[0].name
  virtual_network_id    = data.azurerm_virtual_network.main[var.virtualNetwork.resourceGroupName].id
}

resource azurerm_private_dns_zone_virtual_network_link discovery_bookshelf {
  count                 = var.discovery.enable ? 1 : 0
  name                  = "discovery-bookshelf"
  resource_group_name   = azurerm_private_dns_zone.discovery_bookshelf[0].resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.discovery_bookshelf[0].name
  virtual_network_id    = data.azurerm_virtual_network.main[var.virtualNetwork.resourceGroupName].id
}

resource azurerm_private_endpoint discovery_workspace {
  for_each = {
    for workspace in local.discoveryWorkspaces : workspace.name => workspace
  }
  name                = lower(each.value.name)
  resource_group_name = each.value.resourceGroupName
  location            = each.value.location
  subnet_id           = data.azurerm_subnet.ai_discovery.id
  private_service_connection {
    name                           = azapi_resource.discovery_workspace[each.value.name].name
    private_connection_resource_id = azapi_resource.discovery_workspace[each.value.name].id
    is_manual_connection           = false
    subresource_names = [
      "workspace"
    ]
  }
  private_dns_zone_group {
    name = azurerm_private_dns_zone_virtual_network_link.discovery_workspace[0].name
    private_dns_zone_ids = [
      azurerm_private_dns_zone.discovery_workspace[0].id
    ]
  }
}
